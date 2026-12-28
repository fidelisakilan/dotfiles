#!/usr/bin/env python3
"""Admin password prompt: asks in fuzzel when an app needs admin rights.

polkit (the system service that decides who may do what) calls
BeginAuthentication below. We ask for the password in fuzzel and hand it to
polkit's own library, which checks it. The password is never stored or logged.
Enter accepts, Escape cancels.
"""
import os
import pwd
import subprocess

import gi

gi.require_version("Polkit", "1.0")
gi.require_version("PolkitAgent", "1.0")
from gi.repository import Gio, GLib, Polkit, PolkitAgent

TRIES = 3
HYPR = os.path.expanduser("~/.config/hypr")
OBJECT = "/local/PasswordPrompt"
POLKIT = "org.freedesktop.PolicyKit1"
INTERFACE = Gio.DBusNodeInfo.new_for_xml("""
<node><interface name="org.freedesktop.PolicyKit1.AuthenticationAgent">
  <method name="BeginAuthentication">
    <arg type="s" direction="in"/><arg type="s" direction="in"/>
    <arg type="s" direction="in"/><arg type="a{ss}" direction="in"/>
    <arg type="s" direction="in"/><arg type="a(sa{sv})" direction="in"/>
  </method>
  <method name="CancelAuthentication"><arg type="s" direction="in"/></method>
</interface></node>""").interfaces[0]


class Request:
    """One question from polkit, from the first prompt to the answer."""

    def __init__(self, call, reason, cookie, uid):
        self.call, self.reason, self.cookie = call, reason, cookie
        self.user = Polkit.UnixUser.new(uid)
        self.tries = 0
        self.fuzzel = self.session = None

    def ask(self, note=""):
        try:
            with open(f"{HYPR}/.theme") as f:
                theme = f.read().strip()
        except OSError:
            theme = "dark"
        # fuzzel only runs once at a time, so close an open launcher
        subprocess.run(["pkill", "-x", "fuzzel"], check=False)
        self.fuzzel = Gio.Subprocess.new(
            ["fuzzel", f"--config={HYPR}/fuzzel/{theme}.ini", "--dmenu", "--password",
             "--placeholder=", f"--mesg={note}{self.reason}", "--prompt-only=Password: "],
            Gio.SubprocessFlags.STDOUT_PIPE)
        self.fuzzel.communicate_utf8_async(None, None, self.answered)

    def answered(self, fuzzel, result):
        _, password, _ = fuzzel.communicate_utf8_finish(result)
        if self.call is None:
            return
        if not fuzzel.get_successful() or not password.strip("\n"):
            self.finish("Cancelled")
            return
        self.tries += 1
        self.session = PolkitAgent.Session.new(self.user, self.cookie)
        self.session.connect("request", lambda s, *_: s.response(password.rstrip("\n")))
        self.session.connect("completed", self.checked)
        self.session.initiate()

    def checked(self, _session, accepted):
        if self.call is None:
            return
        if accepted:
            self.finish()
        elif self.tries < TRIES:
            self.ask("Wrong password, try again.\n")
        else:
            self.finish("Wrong password")

    def finish(self, error=None):
        call, self.call = self.call, None
        if error:
            call.return_dbus_error(f"{POLKIT}.Error.Cancelled", error)
        else:
            call.return_value(None)
        next_request()

    def cancel(self):
        if self.fuzzel:
            self.fuzzel.force_exit()
        if self.session:
            self.session.cancel()
        self.finish("Cancelled")


queue = []  # the first one is on screen


def next_request():
    queue.pop(0)
    if queue:
        queue[0].ask()


def on_call(bus, sender, _path, _interface, method, args, call):
    owner = bus.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus",
                          "GetNameOwner", GLib.Variant("(s)", (POLKIT,)), None, 0, -1, None)
    if sender != owner.unpack()[0]:
        call.return_dbus_error(f"{POLKIT}.Error.NotAuthorized", "Only polkit may ask")
        return

    if method == "CancelAuthentication":
        cookie = args.unpack()[0]
        for request in [r for r in queue if r.cookie == cookie]:
            if request is queue[0]:
                request.cancel()
            else:
                queue.remove(request)
                request.call.return_dbus_error(f"{POLKIT}.Error.Cancelled", "Cancelled")
        call.return_value(None)
        return

    _action, message, _icon, _details, cookie, identities = args.unpack()
    uids = [d["uid"] for kind, d in identities if kind == "unix-user"]
    if not uids:
        call.return_dbus_error(f"{POLKIT}.Error.Failed", "No user to ask for")
        return
    # Your own password if it is allowed, otherwise the first user that is
    uid = os.getuid() if os.getuid() in uids else uids[0]
    if uid != os.getuid():
        message += f"\nPassword of {pwd.getpwuid(uid).pw_name}"
    queue.append(Request(call, message, cookie, uid))
    if len(queue) == 1:
        queue[0].ask()


bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
bus.register_object(OBJECT, INTERFACE, on_call, None, None)
session = {"session-id": GLib.Variant("s", os.environ["XDG_SESSION_ID"])}
bus.call_sync(POLKIT, "/org/freedesktop/PolicyKit1/Authority", f"{POLKIT}.Authority",
              "RegisterAuthenticationAgent",
              GLib.Variant("((sa{sv})ss)", (("unix-session", session), os.environ.get("LANG", "C"), OBJECT)),
              None, 0, -1, None)
GLib.MainLoop().run()
