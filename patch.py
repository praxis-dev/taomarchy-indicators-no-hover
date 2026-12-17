#!/usr/bin/env python3
"""Makes the indicators widget without the reveal on hover.

usage: patch.py <folder with the copied files>

The folder holds Indicators.qml and the indicators folder as Omarchy ships
them. Every piece is replaced by exact text and must be found the expected
number of times; otherwise the exit code is 1 and the folder is not to be used.
"""
import pathlib
import sys


def service(name, local):
    return (f'bar?.shell?.firstPartyServiceFor("{name}")',
            f"indicatorHost ? indicatorHost.localStates.{local} : null", 1)


PIECES = {
    "Indicators.qml": [
        # Hover no longer reveals the indicators that are off.
        ("readonly property bool revealInactiveIndicators: alwaysShowIndicators || inTraySection || hoverRevealHeld\n",
         "readonly property bool revealInactiveIndicators: alwaysShowIndicators || inTraySection\n", 1),
        # Hidden, they also take no pointer: clipping alone hides them but
        # leaves them hoverable and clickable over the widgets next to this one.
        ("        clip: true\n",
         "        clip: true\n        visible: root.revealInactiveIndicators\n", 2),
        # The indicators sit in a folder inside the copy, not beside it.
        ('Qt.resolvedUrl("../indicators/"', 'Qt.resolvedUrl("indicators/"', 1),
        # The states Omarchy's services would give (see LocalStates.qml).
        ("  signal refreshRequested()\n",
         "  signal refreshRequested()\n"
         "  readonly property LocalStates localStates: LocalStates {}\n"
         "  onRefreshRequested: localStates.refresh()\n", 1),
    ],
    "indicators/StayAwake.qml": [service("omarchy.idle", "idle")],
    "indicators/Dnd.qml": [service("omarchy.notifications", "notifications")],
    "indicators/NightLight.qml": [service("omarchy.nightlight", "nightlight")],
    "indicators/RemoteSession.qml": [service("omarchy.remote-session", "remoteSession")],
}


def main():
    folder = pathlib.Path(sys.argv[1])
    for name, pieces in PIECES.items():
        path = folder / name
        if not path.is_file():
            sys.exit(f"{name} is gone")
        text = path.read_text(encoding="utf-8")
        for old, new, count in pieces:
            found = text.count(old)
            if found != count:
                sys.exit(f"{name}: expected {count} of {old.strip()!r}, found {found}")
            text = text.replace(old, new)
        path.write_text(text, encoding="utf-8")
    # An indicator that still asks Omarchy for a service would never turn on.
    for path in sorted(folder.rglob("*.qml")):
        if "firstPartyServiceFor" in path.read_text(encoding="utf-8"):
            sys.exit(f"{path.relative_to(folder)} uses a service the copy does not get")


main()
