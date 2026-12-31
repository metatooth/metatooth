/**
 * A model node is one mesh, or holds a mesh for each file it references.
 * @param {Object3D} node
 * @return {Object3D[]} the meshes that make up the node's surface
 */
function surfaceMeshes(node) {
  if (node.isMesh || !node.children) {
    return [node];
  }

  return node.children.filter((child) => child.isMesh);
}

export { surfaceMeshes };
