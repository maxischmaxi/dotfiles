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
import traceback

HEADSET_HID_ID = "HID_ID=0003:0000046D:00000B45"  # PRO X3 LIGHTSPEED dongle
VENDOR_REPORT = 0x50
NETLINK_KOBJECT_UEVENT = 15

SETTLE = 0.5  # let a burst of events finish before reading the levels
QUIET = 1.0  # the headset query answers on the same interface, skip that
IDLE = 30  # seconds between checks for the tmux server and the dongle
RESTART = 5  # pause before watching again after an unexpected error
LOG_LIMIT = 64 * 1024

SCRIPTS = os.path.dirname(os.path.realpath(__file__))
LOG = os.path.join(
    os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"),
    "tmux-battery-watch.log",
)


def log_error():
    """Appends the current traceback to the log, never raises."""
    try:
        os.makedirs(os.path.dirname(LOG), exist_ok=True)
        mode = "a" if os.path.exists(LOG) and os.path.getsize(LOG) < LOG_LIMIT else "w"
        with open(LOG, mode) as file:
            file.write(time.strftime("%Y-%m-%d %H:%M:%S\n") + traceback.format_exc() + "\n")
    except OSError:
        pass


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


def close(fd):
    try:
        os.close(fd)
    except OSError:
        pass


def tmux(*args):
    return subprocess.run(
        ["tmux", *args],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        timeout=10,
    )


def server_alive():
    return tmux("list-clients").returncode == 0


def redraw():
    """Rebuilds the cached line and redraws all clients, False without server."""
    try:
        subprocess.run(
            [os.path.join(SCRIPTS, "battery.sh"), "--refresh"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=20,
        )
    except (OSError, subprocess.TimeoutExpired):
        log_error()  # keep the stale line, the next event tries again
    clients = tmux("list-clients", "-F", "#{client_name}")
    if clients.returncode != 0:
        return False
    for client in clients.stdout.split():
        tmux("refresh-client", "-S", "-t", client)
    return True


def watch():
    """Runs until the tmux server is gone."""
    uevents = socket.socket(socket.AF_NETLINK, socket.SOCK_DGRAM, NETLINK_KOBJECT_UEVENT)
    headset = None
    try:
        uevents.bind((0, 1))  # group 1: kernel uevents

        while True:
            if headset is None:
                headset = open_headset()
            sources = [uevents] if headset is None else [uevents, headset]
            ready, _, _ = select.select(sources, [], [], IDLE)

            if not ready:
                if not server_alive():
                    return
                continue

            changed = False
            if uevents in ready:
                try:
                    changed = b"SUBSYSTEM=power_supply" in uevents.recv(8192)
                except OSError:
                    changed = True  # ENOBUFS: events were dropped, assume a change
            if headset is not None and headset in ready:
                seen, usable = drain(headset)
                changed = changed or seen
                if not usable:  # dongle unplugged
                    close(headset)
                    headset = None
                    time.sleep(1)

            if not changed:
                continue

            time.sleep(SETTLE)
            if not redraw():
                return
            time.sleep(QUIET)
            if headset is not None and not drain(headset)[1]:
                close(headset)
                headset = None
    finally:
        uevents.close()
        if headset is not None:
            close(headset)


def main():
    runtime_dir = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
    try:
        lock = open(os.path.join(runtime_dir, "tmux-battery-watch.lock"), "w")
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return  # already running or no lock file possible

    while True:
        try:
            watch()
            return
        except Exception:
            log_error()
        time.sleep(RESTART)
        try:
            if not server_alive():
                return
        except Exception:
            log_error()
            return  # tmux itself is not usable


if __name__ == "__main__":
    main()
