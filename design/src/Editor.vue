<template>
<div @keydown="key($event)" @keyup="key($event)">
  <Viewer v-bind:component='component' v-bind:tool='tool' ref="viewer"
          tabindex="0" aria-label="Model view"/>
  <nav class="navbar">
    <div class="navbar-brand">
      <div class="navbar-item">
        <a href="https://metatooth.com" target="_blank">
          <img src="./assets/logo.png" width="30" alt="Metatooth">
        </a>
      </div>
    </div>
    <div class="navbar-menu">
      <div class="navbar-start">
        <tool-control
          v-for="control in controls"
          v-bind:key="control.id"
          v-bind:keyLabel="control.id"
          v-bind:keyCode="control.id"
          v-bind:label="control.label"
          v-bind:icon="control.icon"
          v-bind:active="control.active"
          ref="control">
        </tool-control>
      </div>
      <div class="navbar-end">
        <save-control v-bind:modified="modified" ref="save" />
        <command-control
          v-for="command in commands"
          v-bind:command="command.command"
          v-bind:key="command.id"
          v-bind:keyLabel="command.id"
          v-bind:keyCode="command.id"
          v-bind:label="command.label"
          v-bind:icon="command.icon"
          v-bind:enabled="command.enabled"
          ref="command">
        </command-control>
        <div class="navbar-item">
          <a class="button disabled" v-bind:href=assetUrl download>
            <span class="icon">
              <font-awesome-icon icon="download"/>
            </span>
          </a>
        </div>
      </div>
    </div>
  </nav>
  <div v-if="loadError || saveError" class="notification is-danger alert"
       role="alert">
    <span>{{ loadError || saveError }}</span>
    <button v-if="loadError" type="button" class="button is-small"
            @click="load()">
      Retry
    </button>
    <button v-else type="button" class="button is-small"
            @click="saveError = null">
      Dismiss
    </button>
  </div>
  <div class="meta">
    <span>Design x Metatooth</span><br/>
    <span>r{{version}}</span><br/>
    <span>&copy; Metatooth 2020</span><br/>
  </div>
</div>
</template>

<script>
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

import {ComponentNameVar} from './ComponentNameVar.js';
import {DijkstraCmd} from './commands/DijkstraCmd.js';
import {DrawTool} from './tools/DrawTool.js';
import {MeasureTool} from './tools/MeasureTool.js';
import {ModifiedStatusVar} from './ModifiedStatusVar.js';
import {PickTool} from './tools/PickTool.js';
import {RedoCmd} from './commands/RedoCmd.js';
import {RotateTool} from './tools/RotateTool.js';
import {UndoCmd} from './commands/UndoCmd.js';

import CommandControl from './CommandControl.vue';
import SaveControl from './SaveControl.vue';
import ToolControl from './ToolControl.vue';
import Viewer from './Viewer.vue';

export default {
  name: 'editor',
  components: {
    CommandControl,
    ToolControl,
    SaveControl,
    Viewer,
  },
  props: {
    uri: String,
    version: String,
  },
  data: function() {
    return {
      assetUrl: null,
      component: null,
      loadError: null,
      saveError: null,
      saving: false,
      commands: [
        {id: 'z', command: new UndoCmd(this), label: 'Undo', icon: 'undo',
          enabled: true},
        {id: 'y', command: new RedoCmd(this), label: 'Redo', icon: 'redo',
          enabled: true},
      ],
      controls: [
        {id: 'r', tool: new RotateTool,
          label: 'Rotate View', icon: 'sync', cursor: 'default',
          active: true},
        {id: 'm', tool: new MeasureTool,
          label: 'Measure', icon: 'ruler', cursor: 'crosshair',
          active: false},
        {id: 'p', tool: new PickTool,
          label: 'Pick', icon: 'crosshairs', cursor: 'crosshair',
          active: false},
        {id: 'd', tool: new DrawTool,
          label: 'Draw', icon: 'pen-square', cursor: 'crosshair',
          active: false},
      ],
      modified: new ModifiedStatusVar(null, false),
      name: null,
      tool: null,
    };
  },
  computed: {
    unidraw: function() {
      return this.$parent;
    },
    viewer: function() {
      return this.$refs.viewer;
    },
  },
  watch: {
    uri: function( newVal, oldVal ) {
      this.load();
    },
    component: function( newVal, oldVal ) {
      document.body.style.cursor = 'default';
    },
  },
  mounted: function() {
    this.tool = this.controls[0].tool;
  },
  methods: {
    load: function() {
      this.loadError = null;
      document.body.style.cursor = 'wait';

      this.unidraw.catalog.retrieve(this.uri)
          .then((response) => {
            this.component = response;
            this.name = new ComponentNameVar(this.component,
                this.unidraw.catalog);
            this.modified = new ModifiedStatusVar(this.component, false);
          })
          .catch((error) => {
            console.error(error);
            document.body.style.cursor = 'default';
            this.loadError = 'Could not load the model.';
          });
    },
    addObjects: function(clipboard) {
      clipboard.forEach((child) => {
        this.component.add(child);
      });
    },
    activate: function(key) {
      const control = this.controls.find((c) => c.id === key);
      if (!control) {
        return false;
      }

      this.viewer.scene.remove( this.viewer.temp );
      this.viewer.temp = null;
      this.controls.forEach((c) => {
        c.active = c === control;
      });
      document.body.style.cursor = control.cursor;
      this.tool = control.tool;
      this.commands[0].enabled = key !== 'm';
      this.commands[1].enabled = key !== 'm';
      return true;
    },
    key: function( event ) {
      if (event.type == 'keydown') {
        if (!this.activate(event.key)) {
          if ( event.keyCode == 32 ) {
            // SPACE, from the canvas only, so buttons still work
            if (this.component && event.target === this.viewer.$el) {
              event.preventDefault();
              this.drawPaths();
            }
          } else if ( event.keyCode == 83 ) {
            // s
            this.$refs.save.clicked();
          } else if (this.tool.type != 'MeasureTool') {
            this.commands.forEach((elem) => {
              if ( event.key == elem.id ) {
                elem.command.execute();
              }
            });
          }
        }
      }
    },
    drawPaths: function() {
      const strokes = this.component.children
          .map((child) => child.userData.samples)
          .filter(Boolean);
      new DijkstraCmd(this, strokes).execute();
    },
    removeObjects: function(clipboard) {
      clipboard.forEach((obj) => {
        this.component.remove(obj);
      });
    },
  },
};
</script>

<style scoped>
.navbar {
  background-color: #fefefe;
  position: absolute;
  top: 0px;
  width: 100%;
}
.navbar-menu,
.navbar-start,
.navbar-end {
  flex-wrap: wrap;
}
/* Bulma hides the menu on narrow screens, where there is no toggle for it */
@media screen and (max-width: 1023px) {
  .navbar-menu,
  .navbar-start,
  .navbar-end {
    display: flex;
  }
  .navbar-menu {
    box-shadow: none;
  }
}
.alert {
  position: absolute;
  bottom: 100px;
  left: 50%;
  transform: translateX(-50%);
  z-index: 31; /* above Bulma's navbar */
}
.alert .button {
  margin-left: 1em;
}
.meta {
  background-color: transparent;
  color: #fefefe;
  position: absolute;
  bottom: 0px;
  margin: 10px;
  width: calc(100vw - 40px);
  text-align: right;
  user-select: none;
  pointer-events: none;
  z-index: 1;
}
</style>
