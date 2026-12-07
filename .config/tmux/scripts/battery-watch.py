#!/usr/bin/env python3
"""Redraws the tmux battery segment as soon as mouse or headset report a change.

Mouse: kernel uevents of its power_supply device.
Headset: unsolicited reports on the dongle's vendor HID interface.
Started from tmux.conf, one instance per user, exits with the tmux server.
"""

import fcntl
import glob
import os
import select
import socket
import subprocess
import time

HEADSET_HID_ID = "HID_ID=0003:0000046D:00000B45"  # PRO X3 LIGHTSPEED dongle
VENDOR_REPORT = 0x50
NETLINK_KOBJECT_UEVENT = 15

SETTLE = 0.5  # let a burst of events finish before reading the levels
QUIET = 1.0  # the headset query answers on the same interface, skip that
IDLE = 30  # seconds between checks for the tmux server and the dongle

SCRIPTS = os.path.dirname(os.path.realpath(__file__))


def open_headset():
    for uevent in glob.glob("/sys/class/hidraw/hidraw*/device/uevent"):
        try:
            with open(uevent) as file:
                if HEADSET_HID_ID not in file.read():
                    continue
            node = "/dev/" + uevent.split("/")[4]
            return os.open(node, os.O_RDONLY | os.O_NONBLOCK)
        except OSError:
            continue
    return None


def drain(fd):
    """Reads everything pending, returns (saw vendor report, fd still usable)."""
    seen = False
    while True:
        try:
            data = os.read(fd, 256)
        except BlockingIOError:
            return seen, True
        except OSError:
            return seen, False
        if not data:
            return seen, False
        seen = seen or data[0] == VENDOR_REPORT


def tmux(*args):
    return subprocess.run(
        ["tmux", *args], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True
    )


def redraw():
    """Rebuilds the cached line and redraws all clients, False without server."""
    subprocess.run(
        [os.path.join(SCRIPTS, "battery.sh"), "--refresh"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    clients = tmux("list-clients", "-F", "#{client_name}")
    if clients.returncode != 0:
        return False
    for client in clients.stdout.split():
        tmux("refresh-client", "-S", "-t", client)
    return True


def main():
    runtime_dir = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
    lock = open(os.path.join(runtime_dir, "tmux-battery-watch.lock"), "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return  # already running

    uevents = socket.socket(socket.AF_NETLINK, socket.SOCK_DGRAM, NETLINK_KOBJECT_UEVENT)
    uevents.bind((0, 1))  # group 1: kernel uevents
    headset = None

    while True:
        if headset is None:
            headset = open_headset()
        sources = [uevents] if headset is None else [uevents, headset]
        ready, _, _ = select.select(sources, [], [], IDLE)

        if not ready:
            if tmux("list-clients").returncode != 0:
                return
            continue

        changed = False
        if uevents in ready:
            changed = b"SUBSYSTEM=power_supply" in uevents.recv(8192)
        if headset is not None and headset in ready:
            seen, usable = drain(headset)
            changed = changed or seen
            if not usable:  # dongle unplugged
                os.close(headset)
                headset = None
                time.sleep(1)

        if not changed:
            continue

        time.sleep(SETTLE)
        if not redraw():
            return
        time.sleep(QUIET)
        if headset is not None and not drain(headset)[1]:
            os.close(headset)
            headset = None


if __name__ == "__main__":
    main()
