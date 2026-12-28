#!/usr/bin/env python3
import os
import signal
from ctypes import CDLL

os.environ.setdefault("GSK_RENDERER", "cairo")
CDLL("libgtk4-layer-shell.so")

import cairo
import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Gtk4LayerShell", "1.0")
from gi.repository import Gio, GLib, Gtk
from gi.repository import Gtk4LayerShell as Layer

STYLE = os.path.expanduser("~/.local/state/theme/current/osd.css")
INTERFACE = Gio.DBusNodeInfo.new_for_xml("""
<node><interface name="local.Osd">
  <method name="Show">
    <arg type="s" direction="in"/><arg type="u" direction="in"/>
    <arg type="i" direction="in"/>
  </method>
</interface></node>""").interfaces[0]


class Osd:
    def __init__(self):
        self.timer = 0
        self.css = Gtk.CssProvider()
        self.label = Gtk.Label(justify=Gtk.Justification.CENTER)
        self.bar = Gtk.ProgressBar()
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        box.append(self.label)
        box.append(self.bar)
        self.window = Gtk.Window(name="osd", child=box, resizable=False)
        Gtk.StyleContext.add_provider_for_display(
            self.window.get_display(), self.css, Gtk.STYLE_PROVIDER_PRIORITY_USER)
        Layer.init_for_window(self.window)
        Layer.set_namespace(self.window, "osd")
        Layer.set_layer(self.window, Layer.Layer.OVERLAY)
        Layer.set_anchor(self.window, Layer.Edge.BOTTOM, True)
        Layer.set_margin(self.window, Layer.Edge.BOTTOM, 80)
        Layer.set_exclusive_zone(self.window, -1)
        Layer.set_keyboard_mode(self.window, Layer.KeyboardMode.NONE)
        self.window.connect("map", self.let_clicks_through)

    def let_clicks_through(self, window):
        window.get_surface().set_input_region(cairo.Region())

    def show(self, text, milliseconds, percent):
        self.css.load_from_path(STYLE)
        self.label.set_text(text)
        self.bar.set_visible(percent >= 0)
        self.bar.set_fraction(min(max(percent, 0), 100) / 100)
        self.window.set_visible(True)
        if self.timer:
            GLib.source_remove(self.timer)
        self.timer = GLib.timeout_add(milliseconds, self.hide)

    def hide(self):
        self.timer = 0
        self.window.set_visible(False)
        return GLib.SOURCE_REMOVE


def main():
    Gtk.init()
    osd = Osd()
    loop = GLib.MainLoop()

    def called(_bus, _sender, _path, _interface, _method, args, call):
        osd.show(*args.unpack())
        call.return_value(None)

    def connected(bus, _name):
        bus.register_object("/local/Osd", INTERFACE, called, None, None)

    Gio.bus_own_name(Gio.BusType.SESSION, "local.Osd", Gio.BusNameOwnerFlags.NONE,
                     connected, None, lambda *_: loop.quit())
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, loop.quit)
    loop.run()


main()
