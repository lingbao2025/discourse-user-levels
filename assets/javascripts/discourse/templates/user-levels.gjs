import { concat } from "@ember/helper";
import { on } from "@ember/modifier";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { or } from "discourse/truth-helpers";
import { i18n } from "discourse-i18n";

export default <template>
  <div class="user-levels-page">
    {{#if @controller.summary.enabled}}
      {{#if @controller.current}}
        <div
          class="ul-hero ul-hero--custom"
          style={{concat "border-left-color: " @controller.currentColor}}
        >
          <div
            class={{@controller.heroBadgeClass}}
            style={{@controller.heroBadgeStyle}}
          >
            {{#if @controller.hasCustomIcon}}
              <span class="ul-icon-box">
                <img
                  class="ul-icon-img"
                  src={{@controller.current.icon_url}}
                  alt=""
                />
              </span>
            {{else}}
              {{dIcon (or @controller.current.icon "star")}}
            {{/if}}
            <span>LV{{@controller.current.level}}</span>
          </div>
          <div class="ul-hero-main">
            <h1>{{@controller.current.title}}</h1>
            <p class="ul-hero-hint">{{i18n "user_levels.hero_hint"}}</p>
          </div>
          <div class="ul-hero-exp">
            <span>{{i18n "user_levels.exp_total"}}</span>
            <strong>{{@controller.summary.exp_total}}</strong>
          </div>
        </div>

        <section class="ul-card">
          <header class="ul-card-head">
            <h2>{{i18n "user_levels.progress"}}</h2>
            {{#if @controller.summary.max_level}}
              <span class="ul-max">{{i18n "user_levels.max"}}</span>
            {{else}}
              <span class="ul-next">{{i18n
                  "user_levels.next"
                  points=@controller.expToNext
                }}</span>
            {{/if}}
          </header>

          <div class="ul-progress">
            <div class="ul-progress-bar">
              <div
                class="ul-progress-fill"
                style={{concat
                  "width: "
                  @controller.progressPercent
                  "%; background: "
                  @controller.currentColor
                }}
              ></div>
            </div>
            <span class="ul-progress-label">{{@controller.progressPercent}}%</span>
          </div>

          {{#if @controller.nextLevel}}
            <p class="ul-progress-hint">
              LV{{@controller.current.level}}
              →
              LV{{@controller.nextLevel.level}}
              ·
              {{@controller.nextLevel.title}}
            </p>
          {{/if}}
        </section>

        <section class="ul-card">
          <header class="ul-card-head">
            <h2>{{i18n "user_levels.levels_title"}}</h2>
          </header>
          <div class="ul-level-list">
            {{#each @controller.levels as |level|}}
              <div
                class="ul-level-item {{if level.isCurrent 'is-current'}}"
                data-level-id={{level.id}}
              >
                {{#if level.icon_url}}
                  <span class="ul-icon-box">
                    <img
                      class="ul-icon-img"
                      src={{level.icon_url}}
                      alt=""
                    />
                  </span>
                {{else}}
                  <span
                    class="ul-level-dot"
                    style={{concat "background: " level.color}}
                  ></span>
                {{/if}}
                <div class="ul-level-main">
                  <strong>LV{{level.level}}
                    ·
                    {{level.title}}</strong>
                  {{#if level.description}}<small>{{level.description}}</small>{{/if}}
                </div>
                <span class="ul-level-exp">{{level.min_exp}}
                  {{i18n "user_levels.exp_total"}}</span>
              </div>
            {{/each}}
          </div>
        </section>

        <section class="ul-card">
          <header class="ul-card-head">
            <h2>{{i18n "user_levels.awards_title"}}</h2>
            <button
              type="button"
              class="btn btn-default btn-small"
              disabled={{@controller.loading}}
              {{on "click" @controller.refresh}}
            >
              {{i18n "user_levels.refresh"}}
            </button>
          </header>
          <p class="ul-hint">{{i18n "user_levels.auto_hint"}}</p>
          {{#if @controller.recentAwards.length}}
            <ul class="ul-award-list">
              {{#each @controller.recentAwards as |award|}}
                <li class="ul-award-item">
                  <div class="ul-award-main">
                    <strong>{{award.label}}</strong>
                    <small>{{award.created_at}}</small>
                  </div>
                  <span class="ul-award-points">+{{award.points}}</span>
                </li>
              {{/each}}
            </ul>
          {{else}}
            <p class="ul-empty">{{i18n "user_levels.awards_empty"}}</p>
          {{/if}}
        </section>
      {{else}}
        <div class="ul-empty">{{i18n "user_levels.empty_state"}}</div>
      {{/if}}
    {{else}}
      <div class="ul-empty">{{i18n "user_levels.disabled"}}</div>
    {{/if}}
  </div>
</template>;