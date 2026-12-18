import { concat } from "@ember/helper";
import Component from "@glimmer/component";
import { or } from "discourse/truth-helpers";
import dIcon from "discourse/ui-kit/helpers/d-icon";

// Level badge rendered inside the user card, right below the username.
//
// The pill is a <div> on purpose: the card's `.names span { display: block }`
// rule (user-card.scss) would turn a span pill into a block box and push it
// over the title line underneath.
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

  <template>
    {{#if this.level}}
      <div class="ul-card-badge">
        <div
          class="ul-card-badge-pill"
          style={{concat "background: " (or this.level.color "#6b7280")}}
        >
          {{#if this.level.icon_url}}
            <img class="ul-icon-img" src={{this.level.icon_url}} alt="" />
          {{else}}
            {{dIcon (or this.level.icon "star")}}
          {{/if}}
          <span>LV{{this.level.level}} · {{this.level.title}}</span>
        </div>
      </div>
    {{/if}}
  </template>
}