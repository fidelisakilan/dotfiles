#!/usr/bin/env python3
import os
import signal
import time
from ctypes import CDLL
from pathlib import Path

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
  <method name="ToggleClock"/>
</interface></node>""").interfaces[0]


def let_clicks_through(window):
    window.get_surface().set_input_region(cairo.Region())


class Box:
    def __init__(self, edge, margin):
        self.timer = 0
        self.css = Gtk.CssProvider()
        self.label = Gtk.Label(justify=Gtk.Justification.CENTER)
        self.content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        self.content.append(self.label)
        self.window = Gtk.Window(name="osd", child=self.content, resizable=False)
        Gtk.StyleContext.add_provider_for_display(
            self.window.get_display(), self.css, Gtk.STYLE_PROVIDER_PRIORITY_USER)
        Layer.init_for_window(self.window)
        Layer.set_namespace(self.window, "osd")
        Layer.set_layer(self.window, Layer.Layer.OVERLAY)
        Layer.set_anchor(self.window, edge, True)
        Layer.set_margin(self.window, edge, margin)
        Layer.set_exclusive_zone(self.window, -1)
        Layer.set_keyboard_mode(self.window, Layer.KeyboardMode.NONE)
        self.window.connect("map", let_clicks_through)

    def open(self):
        self.css.load_from_path(STYLE)
        self.window.set_visible(True)

    def close(self):
        self.timer = 0
        self.window.set_visible(False)
        return GLib.SOURCE_REMOVE


class Popup(Box):
    def __init__(self):
        super().__init__(Layer.Edge.BOTTOM, 80)
        self.bar = Gtk.ProgressBar()
        self.content.append(self.bar)

    def show(self, text, milliseconds, percent):
        if self.timer:
            GLib.source_remove(self.timer)
        self.label.set_text(text)
        self.bar.set_visible(percent >= 0)
        self.bar.set_fraction(min(max(percent, 0), 100) / 100)
        self.open()
        self.timer = GLib.timeout_add(milliseconds, self.close)


def batteries():
    for battery in Path("/sys/class/power_supply").glob("*"):
        try:
            if (battery / "type").read_text().strip() != "Battery":
                continue
            scope = battery / "scope"
            if scope.exists() and scope.read_text().strip() == "Device":
                continue
            level, state = ((battery / name).read_text().strip()
                            for name in ("capacity", "status"))
            yield f"Battery {level}% ({state})"
        except OSError:
            continue


class Clock(Box):
    def __init__(self):
        super().__init__(Layer.Edge.TOP, 20)

    def toggle(self):
        if self.timer:
            GLib.source_remove(self.timer)
            self.close()
        else:
            self.tick()
            self.open()

    def tick(self):
        self.label.set_text("\n".join([time.strftime("%m/%d/%Y %I:%M:%S %p"), *batteries()]))
        self.timer = GLib.timeout_add(1005 - int(time.time() * 1000) % 1000, self.tick)
        return GLib.SOURCE_REMOVE


def main():
    Gtk.init()
    popup, clock = Popup(), Clock()
    loop = GLib.MainLoop()

    def called(_bus, _sender, _path, _interface, method, args, call):
        if method == "Show":
            popup.show(*args.unpack())
        else:
            clock.toggle()
        call.return_value(None)

    def connected(bus, _name):
        bus.register_object("/local/Osd", INTERFACE, called, None, None)

    Gio.bus_own_name(Gio.BusType.SESSION, "local.Osd", Gio.BusNameOwnerFlags.NONE,
                     connected, None, lambda *_: loop.quit())
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, loop.quit)
    loop.run()


main()
