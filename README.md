# taomarchy-indicators-no-hover

Omarchy's bar has a spot for state indicators: screen recording, do not
disturb, stay awake, night light, a queued reminder and three security
warnings. While a state is off its icon is hidden, and moving the pointer over
that spot slides all the hidden ones out, dimmed, pushing the widgets next to
them aside. This tweak replaces the widget with a copy that does nothing on
hover.

- An indicator is on the bar only while its state is on. A click on it still
  turns the state off, as before.
- Nothing appears, moves or reacts when the pointer passes over the spot.
- A state can no longer be turned on from the bar. Use Omarchy's menu or its
  keys for that.
- The widget's "Always Show" setting still works: with it on, the indicators
  that are off stay on the bar, dimmed, and can be clicked.

## How it works

The copy is not stored here. `rebuild` makes it from the widget packaged with
Omarchy: it copies `Indicators.qml` and the `indicators` folder to
`~/.config/omarchy/plugins/<user>.indicators`, and `patch.py` replaces a few
pieces of them. A post-update hook runs `rebuild` at the end of every
`omarchy update`, so the copy always carries the current Omarchy code,
including indicators added later.

Omarchy gives its idle, notification, night light and remote session services
to its own widgets only, so in a plain copy the stay awake, do not disturb,
night light and remote session indicators would never turn on. `LocalStates.qml`
(kept here) reads those four states from the shell's own commands every three
seconds, and turns them off through the same commands. An indicator can
therefore appear up to three seconds after its state changed.

If an update changes one of the replaced pieces, or adds an indicator that
needs a service the copy does not get, the rebuild fails with a desktop
notification and the previous copy stays in use. Fix `patch.py` and run
`./rebuild`.

After `./rebuild` changed a copy that is already on the bar, restart the
shell: `omarchy restart shell`.

## Install

```
git clone https://github.com/praxis-dev/taomarchy-indicators-no-hover ~/.local/share/taomarchy-indicators-no-hover
cd ~/.local/share/taomarchy-indicators-no-hover
./install.sh
```

It installs the hook
(`~/.config/omarchy/hooks/post-update.d/indicators-no-hover`), builds the
widget and switches `~/.config/omarchy/shell.json` from `omarchy.indicators`
to the copy.

## Remove

Put `omarchy.indicators` back in `shell.json`, delete the hook and the
`<user>.indicators` folder in `~/.config/omarchy/plugins`.
