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
  this.tree = null;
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
    this.tree = null;
  },

  addEdge: function (v, w) {
    const vid = this.id(v);
    const wid = this.id(w);
    // Keep the stored vertices, which later additions cannot change
    this.adjacency.get(vid).push(this.get(wid));
    this.adjacency.get(wid).push(this.get(vid));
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
    // Every cell the epsilon radius reaches, usually just one
    const [xs, ys, zs] = [v.x, v.y, v.z].map((c) => [
      ...new Set([Math.floor(c - this.epsilon), Math.floor(c + this.epsilon)]),
    ]);

    for (const x of xs) {
      for (const y of ys) {
        for (const z of zs) {
          const cell = x + "," + y + "," + z;
          const index = (this.cells.get(cell) || []).findIndex(
            (u) => u.distanceTo(v) < this.epsilon,
          );
          if (index >= 0) {
            return cell + ":" + index;
          }
        }
      }
    }
  },

  /**
   * @param {Vector3} v
   * @return {Vector3|undefined} the vertex closest to v
   */
  nearest: function (v) {
    if (!this.tree) {
      this.tree = this.index(Array.from(this.cells.values()).flat(), 0);
    }

    let best;
    let distance = Infinity;
    const search = (node) => {
      if (!node) {
        return;
      }

      const d = node.vertex.distanceToSquared(v);
      if (d < distance) {
        distance = d;
        best = node.vertex;
      }

      const gap = v[node.axis] - node.vertex[node.axis];
      search(gap < 0 ? node.left : node.right);
      // The far side can only matter if the split is closer than the best
      if (gap * gap < distance) {
        search(gap < 0 ? node.right : node.left);
      }
    };
    search(this.tree);

    return best;
  },

  /**
   * Build a k-d tree, so that nearest() need not visit every vertex.
   * @protected
   * @param {Vector3[]} vertices
   * @param {number} depth
   * @return {Object|null}
   */
  index: function (vertices, depth) {
    if (vertices.length === 0) {
      return null;
    }

    const axis = "xyz"[depth % 3];
    vertices.sort((a, b) => a[axis] - b[axis]);
    const mid = vertices.length >> 1;

    return {
      axis,
      vertex: vertices[mid],
      left: this.index(vertices.slice(0, mid), depth + 1),
      right: this.index(vertices.slice(mid + 1), depth + 1),
    };
  },
});

export { Graph };
