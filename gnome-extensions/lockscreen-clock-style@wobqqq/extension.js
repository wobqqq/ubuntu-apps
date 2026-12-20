// The lock screen draws white text straight on the wallpaper, so on light or busy
// pictures the clock disappears. A translucent black layer over the whole
// wallpaper keeps the picture visible and the text readable.
//
// session-modes is only "unlock-dialog": enable() runs when the screen locks, once
// the unlock dialog exists, and disable() when it unlocks. The layer sits right
// above the dialog's background group, not inside it, because a wallpaper change
// (or Lockscreen Extension) rebuilds that group and would destroy it.
import Clutter from 'gi://Clutter';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

export default class LockScreenClockStyle extends Extension {
    enable() {
        const dialog = Main.screenShield._dialog;
        if (!dialog?._backgroundGroup)
            return;

        this._dim = new St.Widget({style_class: 'lockscreen-clock-style-dim'});
        this._dim.add_constraint(new Clutter.BindConstraint({
            source: dialog,
            coordinate: Clutter.BindCoordinate.SIZE,
        }));
        dialog.insert_child_above(this._dim, dialog._backgroundGroup);
    }

    disable() {
        this._dim?.destroy();
        this._dim = null;
    }
}
