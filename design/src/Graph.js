/**
 * An undirected graph represented by an adjacency list. Vertices are kept in
 * unit cells, created as needed, so a mesh of any size fits.
 * @constructor
 */
function Graph() {
  this.type = "Graph";
  this.adjacency = new Map();
  this.cells = new Map();
  this.count = 0;
  this.epsilon = 1e-6;
}

Object.assign(Graph.prototype, {
  constructor: Graph,

  isGraph: true,

  cell: function (v) {
    return [v.x, v.y, v.z].map(Math.floor).join(",");
  },

  addVertex: function (v) {
    if (this.id(v) !== undefined) {
      return;
    }

    const cell = this.cell(v);
    if (!this.cells.has(cell)) {
      this.cells.set(cell, []);
    }
    this.cells.get(cell).push(v);
    this.adjacency.set(this.id(v), []);
    this.count++;
  },

  addEdge: function (v, w) {
    this.adjacency.get(this.id(v)).push(w);
    this.adjacency.get(this.id(w)).push(v);
  },

  get: function (key) {
    const [cell, index] = key.split(":");
    return this.cells.get(cell)[index];
  },

  /**
   * @param {Vector3} v
   * @return {string|undefined} the id of the vertex within epsilon of v
   */
  id: function (v) {
    const cell = this.cell(v);
    const index = (this.cells.get(cell) || []).findIndex(
      (u) => u.distanceTo(v) < this.epsilon,
    );

    return index < 0 ? undefined : cell + ":" + index;
  },

  /**
   * @param {Vector3} v
   * @return {Vector3|undefined} the vertex closest to v
   */
  nearest: function (v) {
    let best;
    let distance = Infinity;
    this.cells.forEach((vertices) => {
      vertices.forEach((u) => {
        const d = u.distanceToSquared(v);
        if (d < distance) {
          distance = d;
          best = u;
        }
      });
    });

    return best;
  },
});

export { Graph };
