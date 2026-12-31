/**
 * Run a save request. Only mark the component clean if nothing was edited
 * while the request was in flight.
 * @param {Editor} editor
 * @param {Function} request starts the save and resolves to its success
 * @return {Promise<{ok: boolean, current: boolean}>}
 */
function saveSnapshot(editor, request) {
  const unidraw = editor.unidraw;
  const comp = editor.component;
  const modified = editor.modified;
  const latest = unidraw.latest(comp);

  editor.saving = true;
  editor.saveError = null;

  return request()
    .then((ok) => {
      const current = unidraw.latest(comp) === latest;
      if (ok && current) {
        modified.modified = false;
        unidraw.clearHistory(comp);
      } else if (ok) {
        modified.modified = true;
        unidraw.keepModified(comp);
      }
      editor.saving = false;
      return { ok, current };
    })
    .catch((error) => {
      console.error(error);
      editor.saving = false;
      editor.saveError = "Your changes were not saved. Please try again.";
      return { ok: false, current: false, failed: true };
    });
}

export { saveSnapshot };
