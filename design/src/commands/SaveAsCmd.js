/*
 * Copyright (c) 1990, 1991 Stanford University
 *
 * Permission to use, copy, modify, distribute, and sell this software and its
 * documentation for any purpose is hereby granted without fee, provided
 * that the above copyright notice appear in all copies and that both that
 * copyright notice and this permission notice appear in supporting
 * documentation, and that the name of Stanford not be used in advertising or
 * publicity pertaining to distribution of the software without specific,
 * written prior permission.  Stanford makes no representations about
 * the suitability of this software for any purpose.  It is provided "as is"
 * without express or implied warranty.
 *
 * STANFORD DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE,
 * INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS.
 * IN NO EVENT SHALL STANFORD BE LIABLE FOR ANY SPECIAL, INDIRECT OR
 * CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE,
 * DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR
 * OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION
 * WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
 */

import { Command } from "./Command.js";
import { saveSnapshot } from "./saveSnapshot.js";

/**
 * Description: save as command
 * @constructor
 * @param {Editor} editor: the editor the command acts within
 */
function SaveAsCmd(editor) {
  Command.call(this, editor, null);
  this.type = "SaveAsCmd";
}

SaveAsCmd.prototype = Object.assign(Object.create(Command.prototype), {
  constructor: SaveAsCmd,

  isSaveAsCmd: true,

  execute: function () {
    const editor = this.editor;
    const comp = editor.component;
    const namevar = editor.name;
    if (!comp || !namevar || editor.saving) {
      return Promise.resolve();
    }

    const oldname = namevar.name;
    const catalog = editor.unidraw.catalog;

    return saveSnapshot(editor, () => catalog.create(comp, oldname)).then(
      ({ ok }) => {
        if (!ok) {
          return;
        }

        const name = catalog.name(comp);
        namevar.name = name;

        // Point a refresh or bookmark at the new plan, without reloading,
        // which would lose any edit made since the save started
        if (oldname.match(/^\/assets/)) {
          const arr = name.split("/");
          window.history.replaceState(null, "", "?plan=" + arr[2]);
        }
      },
    );
  },
});

export { SaveAsCmd };
