/**
 * A binary heap that pops the entry with the lowest priority first.
 * @constructor
 */
function MinQueue() {
  this.heap = [];
}

Object.assign(MinQueue.prototype, {
  constructor: MinQueue,

  push: function (value, priority) {
    const heap = this.heap;
    let i = heap.length;
    while (i > 0) {
      const parent = (i - 1) >> 1;
      if (heap[parent].priority <= priority) {
        break;
      }
      heap[i] = heap[parent];
      i = parent;
    }
    heap[i] = { value, priority };
  },

  /**
   * @return {{value: *, priority: number}|undefined}
   */
  pop: function () {
    const heap = this.heap;
    const top = heap[0];
    const last = heap.pop();
    if (heap.length > 0) {
      let i = 0;
      for (let child = 1; child < heap.length; child = 2 * i + 1) {
        const right = child + 1;
        if (
          right < heap.length &&
          heap[right].priority < heap[child].priority
        ) {
          child = right;
        }
        if (heap[child].priority >= last.priority) {
          break;
        }
        heap[i] = heap[child];
        i = child;
      }
      heap[i] = last;
    }
    return top;
  },
});

export { MinQueue };
