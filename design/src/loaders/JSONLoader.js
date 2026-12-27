/**
 * @author Alexander Gessler / http://www.greentoken.de/
 * https://github.com/acgessler
 *
 * Loader for models imported with Open Asset Import Library
 * (http://assimp.sf.net) through assimp2json
 * (https://github.com/acgessler/assimp2json).
 *
 * Supports any input format that assimp supports, including 3ds, obj,
 * dae, blend, fbx, x, ms3d, lwo (and many more).
 *
 * See webgl_loader_assimp2json example.
 */

import { BufferGeometry } from "three";
import { Color } from "three";
import { Face3 } from "three";
import { FileLoader } from "three";
import { Geometry } from "three";
import { Line } from "three";
import { LineBasicMaterial } from "three";
import { Loader } from "three";
import { Matrix4 } from "three";
import { Mesh } from "three";
import { MeshPhongMaterial } from "three";
import { Object3D } from "three";
import { Points } from "three";
import { PointsMaterial } from "three";
import { Vector3 } from "three";

import { STLLoader } from "three/examples/jsm/loaders/STLLoader.js";

/**
 * Imports from assimp2json format.
 * @constructor
 * @param {LoadingManager} manager
 */
function JSONLoader(manager) {
  Loader.call(this, manager);
  this.type = "JSONLoader";
}

JSONLoader.prototype = Object.assign(Object.create(Loader.prototype), {
  constructor: JSONLoader,

  isJSONLoader: true,

  load: function (url, onLoad, onProgress, onError) {
    const scope = this;

    const loader = new FileLoader(scope.manager);
    loader.setPath(scope.path);
    loader.setRequestHeader(scope.requestHeader);

    loader.load(
      url,
      function (text) {
        // Decoding, validation and parsing failures all end in onError
        new Promise((resolve) => resolve(JSON.parse(text)))
          .then((json) => {
            const metadata = json.__metadata__;
            if (typeof metadata !== "undefined") {
              if (metadata.format !== "assimp2json") {
                throw new Error("Not an assimp2json scene");
              } else if (metadata.version < 100 || metadata.version >= 200) {
                throw new Error("Unsupported assimp2json file format version");
              }
            }

            return scope.parse(json);
          })
          .then(onLoad, onError);
      },
      onProgress,
      onError,
    );
  },

  parse: function (json) {
    const meshes = this.parseList(json.meshes, this.parseMesh);
    const meshrefs = this.parseList(json.meshrefs, this.parseMeshRef);
    const materials = this.parseList(json.materials, this.parseMaterial);
    return this.parseObject(json, json.rootnode, meshes, meshrefs, materials);
  },

  parseList: function (json = [], handler) {
    const items = new Array(json.length);
    for (let i = 0; i < json.length; i++) {
      items[i] = handler.call(this, json[i]);
    }
    return items;
  },

  /**
   * Create a THREE.MeshPhongMaterial from an assimp Material description
   * @param {JSON} json
   * @return {MeshPhongMaterial}
   */
  parseMaterial: function (json) {
    /**
     * Convert array to THREE.Color
     * @param {Array} arr
     * @return {Color}
     */
    function toColor(arr) {
      const col = new Color();
      col.setRGB(arr[0], arr[1], arr[2]);
      return col;
    }

    const props = {
      flatShading: false,
    };

    json.properties.forEach((prop) => {
      if (prop.key === "?mat.name") {
        props.name = prop.value;
      } else if (prop.key === "?clr.diffuse") {
        props.color = toColor(prop.value);
      } else if (prop.key === "?clr.specular") {
        props.specular = toColor(prop.value);
      } else if (prop.key === "?clr.ambient") {
        props.ambient = toColor(prop.value);
      } else if (prop.key === "?clr.emissive") {
        props.emissive = toColor(prop.value);
      } else if (prop.key === "?mat.shadingm") {
        if (prop.value === 1) {
          props.flatShading = true;
        }
      } else if (
        prop.key === "$mat.shininess" ||
        prop.key === "?mat.shininess"
      ) {
        props.shininess = prop.value;
      }
    });

    return new MeshPhongMaterial(props);
  },

  /**
   * Create a THREE.Geometry from an assimp2json mesh description
   * @param {JSON} json
   * @return {Geometry}
   */
  parseMesh: function (json) {
    return new Promise((resolve) => {
      const geometry = new Geometry();

      for (let data = json.vertices, i = 0, e = data.length; i < e;) {
        geometry.vertices.push(new Vector3(data[i++], data[i++], data[i++]));
      }

      for (let data = json.faces, i = 0, e = data.length; i < e;) {
        geometry.faces.push(new Face3(data[i++], data[i++], data[i++]));
      }

      geometry.computeFaceNormals();
      geometry.computeVertexNormals();

      resolve(geometry);
    });
  },

  /**
   * Create a THREE.Mesh from a mesh reference
   * @param {JSON} data
   * @return {Geometry}
   */
  parseMeshRef: function (data) {
    const loader = new STLLoader();
    return new Promise((resolve, reject) => {
      loader.load(
        data.url,
        function (geometry) {
          geometry.sourceUrl = data.url;
          resolve(geometry);
        },
        undefined,
        reject,
      );
    });
  },

  /**
   * Create a THREE.Mesh from an assimp description
   * @param {JSON} json
   * @param {JSON} node
   * @param {Array} meshes
   * @param {Array} meshrefs
   * @param {Array} materials
   * @return {Mesh}
   */
  parseObject: function (json, node, meshes, meshrefs, materials) {
    const pending = [];

    let o;
    if (node.meshes) {
      const first = json.meshes[node.meshes[0]];
      const type = first.primitivetypes;
      const material = materials[first.materialindex];
      const geometries = Promise.all(node.meshes.map((index) => meshes[index]));

      if (type === 1 || type === 2) {
        const Material = type === 1 ? PointsMaterial : LineBasicMaterial;
        const Primitive = type === 1 ? Points : Line;
        o = new Primitive(
          new BufferGeometry(),
          new Material({ color: material.color }),
        );
        pending.push(
          geometries.then((list) => {
            o.geometry.setFromPoints([].concat(...list.map((g) => g.vertices)));
          }),
        );
      } else {
        o = new Mesh(new Geometry(), material);
        pending.push(
          geometries.then((list) => {
            list.forEach((geometry) => {
              o.geometry.mergeMesh(new Mesh(geometry));
            });
          }),
        );
      }
    } else if (node.meshrefs) {
      const materialOf = (index) =>
        materials[json.meshrefs[index].materialindex];

      if (node.meshrefs.length === 1) {
        const index = node.meshrefs[0];
        o = new Mesh(new BufferGeometry(), materialOf(index));
        pending.push(
          meshrefs[index].then((geometry) => {
            o.geometry = geometry;
          }),
        );
      } else {
        // Kept apart, so that each keeps its own source URL
        o = new Object3D();
        pending.push(
          Promise.all(node.meshrefs.map((index) => meshrefs[index])).then(
            (list) => {
              list.forEach((geometry, i) => {
                o.add(new Mesh(geometry, materialOf(node.meshrefs[i])));
              });
            },
          ),
        );
      }
    } else {
      o = new Object3D();
    }

    o.name = node.name || "";
    o.matrix = new Matrix4().fromArray(node.transformation);
    o.matrix.decompose(o.position, o.quaternion, o.scale);

    const children = (node.children || []).map((child) =>
      this.parseObject(json, child, meshes, meshrefs, materials),
    );
    pending.push(
      Promise.all(children).then((list) => {
        list.forEach((child) => o.add(child));
      }),
    );

    return Promise.all(pending).then(() => {
      return o;
    });
  },
});

export { JSONLoader };
