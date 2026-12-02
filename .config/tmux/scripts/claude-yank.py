#!/usr/bin/python3
"""Clean a copy-mode selection taken from a Claude Code pane.

Reads the selection on stdin, drops the TUI's left padding and message
markers, then puts the result into the clipboard and the tmux buffer.

Args: rectangle_toggle selection_start_x selection_start_y
      selection_end_x selection_end_y
"""
import re
import subprocess
import sys

PAD = "  "
# message bullet, prompt and tool-output markers at the start of a line
MARKER = re.compile(rf"^([{PAD}]*)([●⏺❯⎿])([{PAD}]+|$)")
LEADING = re.compile(rf"^[{PAD}]*")


def start_column(argv):
    """Column of the first selected cell, 0 if unknown or irrelevant."""
    try:
        rect, sx, sy, ex, ey = (int(a) for a in argv[:5])
    except ValueError:
        return 0
    if rect:
        # every line starts at the same column
        return 0
    return min((sy, sx), (ey, ex))[1]


def clean(text, first_col=0):
    lines = [line.rstrip() for line in text.split("\n")]
    lines = [MARKER.sub(lambda m: " " * len(m.group(0)), line) for line in lines]
    lines = [line.rstrip() for line in lines]

    def indent(line):
        return len(LEADING.match(line).group(0))

    # the first line may start mid-line, so its indent counts from first_col
    offsets = [first_col] + [0] * (len(lines) - 1)
    depths = [off + indent(line) for off, line in zip(offsets, lines) if line]
    common = min(depths, default=0)

    out = []
    for off, line in zip(offsets, lines):
        cut = min(indent(line), max(0, common - off))
        out.append(line[cut:])

    while out and not out[0]:
        out.pop(0)
    while out and not out[-1]:
        out.pop()
    return "\n".join(out)


def main():
    text = sys.stdin.buffer.read().decode("utf-8", errors="replace")
    result = clean(text, start_column(sys.argv[1:]))
    if not result:
        return
    data = result.encode()
    subprocess.run(["tmux", "load-buffer", "-"], input=data, check=False)
    subprocess.run(["wl-copy"], input=data, check=False)


if __name__ == "__main__":
    main()
