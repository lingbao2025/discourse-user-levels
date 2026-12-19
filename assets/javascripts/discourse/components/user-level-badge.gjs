import Component from "@glimmer/component";
import dIcon from "discourse/ui-kit/helpers/d-icon";

// Level badge rendered inside the user card, right below the username.
//
// The pill is a <div> on purpose: the card's `.names span { display: block }`
// rule (user-card.scss) would turn a span pill into a block box and push it
// over the title line underneath.
//
// A level with a custom uploaded icon drops the solid level color background
// (the icon is drawn as-is, at its original aspect ratio), while the built-in
// icon keeps the colored pill.
export default class UserLevelBadge extends Component {
  get level() {
    // renderInOutlet curries the outlet args onto the component, while a
    // file-based connector receives them under @outletArgs. Accept both.
    const user = this.args.user || this.args.outletArgs?.user;
    const level = user?.user_level;
    if (!level || !level.level) {
      return null;
    }
    return level;
  }

  get hasCustomIcon() {
    return !!this.level?.icon_url;
  }

  get pillClass() {
    return this.hasCustomIcon
      ? "ul-card-badge-pill ul-card-badge-pill--custom"
      : "ul-card-badge-pill";
  }

  get pillStyle() {
    if (this.hasCustomIcon) {
      return "";
    }
    return `background: ${this.level.color || "#6b7280"}`;
  }

  get glyphIcon() {
    return this.level.icon || "star";
  }

  get label() {
    // A custom uploaded icon already conveys the level, so the text next to it
    // is just the title. Built-in glyph levels keep the "LVx · title" label.
    if (this.hasCustomIcon) {
      return this.level.title || "";
    }
    return `LV${this.level.level} · ${this.level.title}`;
  }

  <template>
    {{#if this.level}}
      <div class="ul-card-badge">
        <div class={{this.pillClass}} style={{this.pillStyle}}>
          {{#if this.hasCustomIcon}}
            <span class="ul-icon-box">
              <img class="ul-icon-img" src={{this.level.icon_url}} alt="" />
            </span>
          {{else}}
            {{dIcon this.glyphIcon}}
          {{/if}}
          <span class="ul-card-badge-text">{{this.label}}</span>
        </div>
      </div>
    {{/if}}
  </template>
}
