import Component from "@glimmer/component";
import { service } from "@ember/service";
import dIcon from "discourse/ui-kit/helpers/d-icon";

// Level badge shown in the post author line, right after the username.
//
// A custom uploaded icon is drawn in place of the built-in glyph, kept at its
// original aspect ratio, and the text next to it is the title alone.
// Built-in glyph levels keep the opt-in "LVx - title" label.
//
// Rendered into the `post-meta-data-poster-name__after` sub-outlet. The main
// outlet's block carries the username markup, and a connector registered
// there replaces that block (curryComponent captures it with hasBlock=false),
// so the badge must stay out of the main outlet.
export default class PostLevelBadge extends Component {
  @service siteSettings;

  get level() {
    // The outlet passes lazyHash(post=..., user=...) as @outletArgs.
    const post = this.args.outletArgs?.post || this.args.post;
    const level = post?.user_level;
    if (!level || !level.level) {
      return null;
    }
    return level;
  }

  get hasCustomIcon() {
    return !!this.level?.icon_url;
  }

  get showLabel() {
    // A custom uploaded icon already conveys the level: hide the title text.
    // Built-in glyph levels only show text when the site setting asks for it.
    if (this.hasCustomIcon) {
      return false;
    }
    return this.siteSettings.user_levels_show_poster_label;
  }

  get title() {
    const level = this.level;
    return `LV${level.level} \u00b7 ${level.title}`;
  }

  get glyphStyle() {
    return `background: ${this.level.color || "#6b7280"}`;
  }

  get glyphIcon() {
    return this.level.icon || "star";
  }

  get label() {
    // A custom uploaded icon already conveys the level, so the text next to it
    // is just the title. Built-in glyph levels keep the "LVx - title" label.
    if (this.hasCustomIcon) {
      return this.level.title || "";
    }
    return `LV${this.level.level} \u00b7 ${this.level.title}`;
  }

  get badgeClass() {
    return this.hasCustomIcon
      ? "ul-poster-badge ul-poster-badge--custom"
      : "ul-poster-badge";
  }

  <template>
    {{#if this.level}}
      <span class={{this.badgeClass}} title={{this.title}}>
        {{#if this.hasCustomIcon}}
          <img class="ul-poster-icon" src={{this.level.icon_url}} alt="" />
        {{else}}
          <span class="ul-poster-glyph" style={{this.glyphStyle}}>
            {{dIcon this.glyphIcon}}
          </span>
        {{/if}}
        {{#if this.showLabel}}
          <span class="ul-poster-label">{{this.label}}</span>
        {{/if}}
      </span>
    {{/if}}
  </template>
}
