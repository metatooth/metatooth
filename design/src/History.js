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

/**
 * Description: maintain a history of past & future commands to allow
 * for undo & redo operations.
 * @constructor
 */
function History() {
  this.type = "History";
  this.past = [];
  this.future = [];
}

Object.assign(History.prototype, {
  constructor: History,

  isHistory: true,

  /**
   * Log a new command, keeping at most max of them.
   * @param {Command} command
   * @param {number} max
   */
  push: function (command, max) {
    this.future.splice(0, this.future.length);
    this.past.unshift(command);
    this.past.splice(max);
  },

  clear: function () {
    this.past.splice(0, this.past.length);
    this.future.splice(0, this.future.length);
  },

  /**
   * @return {Command} the last command still in effect
   */
  latest: function () {
    return this.past[0];
  },

  /**
   * Stop undo and redo from marking the component unmodified. Used when what
   * was saved is no longer what is on screen.
   */
  keepModified: function () {
    this.past.concat(this.future).forEach((command) => {
      if (command.isMacroCmd) {
        command.cmds = command.cmds.filter((cmd) => !cmd.isDirtyCmd);
      }
    });
  },
});

export { History };
