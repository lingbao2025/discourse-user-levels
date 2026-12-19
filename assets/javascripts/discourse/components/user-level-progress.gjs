import Component from "@glimmer/component";
import { service } from "@ember/service";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

// Level progress row for the user card: the LVx -> LVx+1 bar that replaces the
// raw score line.
//
// Custom-icon levels render "current icon -> next icon" with the progress bar
// between them; built-in glyph levels fall back to the LVx -> LVx+1 text.
//
// Rendered into `user-card-metadata`, a plain outlet with no block, so a
// connector here is safe (nothing to replace).
export default class UserLevelProgress extends Component {
  @service siteSettings;

  get level() {
    const user = this.args.user || this.args.outletArgs?.user;
    const level = user?.user_level;
    if (!level || !level.level) {
      return null;
    }
    return level;
  }

  get isMax() {
    return this.level?.max_level === true || !this.level?.next_level;
  }

  get percent() {
    const value = Number(this.level?.progress || 0);
    return Math.max(0, Math.min(100, value));
  }

  get fillStyle() {
    return `width: ${this.percent}%`;
  }

  get hasCustomIcon() {
    return !!this.level?.icon_url;
  }

  // Next level's icon. The server sends it alongside the progress fields.
  get hasNextCustomIcon() {
    return !!this.level?.next_icon_url;
  }

  get showIcons() {
    return this.hasCustomIcon && !this.isMax && this.hasNextCustomIcon;
  }

  get glyphStyle() {
    return `background: ${this.level.color || "#6b7280"}`;
  }

  get glyphIcon() {
    return this.level.icon || "star";
  }

  get nextGlyphStyle() {
    return `background: ${this.level.next_color || "#6b7280"}`;
  }

  get nextGlyphIcon() {
    return this.level.next_icon || "star";
  }

  // "LV1 -> LV2" on the left, "91 / 200" on the right.
  get levelsLabel() {
    return `LV${this.level.level} \u2192 LV${this.level.next_level}`;
  }

  get expLabel() {
    return `${this.level.exp} / ${this.level.next_min_exp}`;
  }

  get title() {
    if (this.isMax) {
      return i18n("user_levels.card.max");
    }
    return i18n("user_levels.card.to_next", {
      level: this.level.next_level,
      points: Math.max(0, this.level.next_min_exp - this.level.exp),
    });
  }

  <template>
    {{#if this.level}}
      <div
        class="user-card-metadata-outlet ul-progress-row"
        title={{this.title}}
      >
        {{#if this.isMax}}
          <div class="ul-progress-head">
            {{#if this.hasCustomIcon}}
              <img
                class="ul-progress-icon"
                src={{this.level.icon_url}}
                alt=""
              />
            {{else}}
              <span class="ul-progress-glyph" style={{this.glyphStyle}}>
                {{dIcon this.glyphIcon}}
              </span>
            {{/if}}
            <span class="ul-progress-levels">LV{{this.level.level}}</span>
            <span class="ul-progress-max">{{i18n
                "user_levels.card.max"
              }}</span>
          </div>
        {{else if this.showIcons}}
          <div class="ul-progress-head ul-progress-head--icons">
            <img
              class="ul-progress-icon ul-progress-icon--current"
              src={{this.level.icon_url}}
              alt="LV{{this.level.level}}"
            />
            <div class="ul-progress-track">
              <div class="ul-progress-fill" style={{this.fillStyle}}></div>
            </div>
            <img
              class="ul-progress-icon ul-progress-icon--next"
              src={{this.level.next_icon_url}}
              alt="LV{{this.level.next_level}}"
            />
          </div>
          <div class="ul-progress-foot">
            <span class="ul-progress-levels">{{this.levelsLabel}}</span>
            <span class="ul-progress-exp">{{this.expLabel}}</span>
          </div>
        {{else}}
          <div class="ul-progress-head">
            {{#if this.hasCustomIcon}}
              <img
                class="ul-progress-icon"
                src={{this.level.icon_url}}
                alt=""
              />
            {{else}}
              <span class="ul-progress-glyph" style={{this.glyphStyle}}>
                {{dIcon this.glyphIcon}}
              </span>
            {{/if}}
            <span class="ul-progress-levels">{{this.levelsLabel}}</span>
            <span class="ul-progress-exp">{{this.expLabel}}</span>
          </div>
          <div class="ul-progress-track">
            <div class="ul-progress-fill" style={{this.fillStyle}}></div>
          </div>
        {{/if}}
      </div>
    {{/if}}
  </template>
}
