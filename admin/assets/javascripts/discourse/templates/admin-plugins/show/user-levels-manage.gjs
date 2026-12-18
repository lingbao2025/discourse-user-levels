import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { eq } from "discourse/truth-helpers";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default <template>
  <div class="user-levels-admin">
    <h1>{{i18n "user_levels.admin.title"}}</h1>

    {{#if @controller.notice}}
      <div class="ul-notice">{{@controller.notice.text}}</div>
    {{/if}}
    {{#if @controller.errorNotice}}
      <div class="ul-notice ul-notice--error">{{@controller.errorNotice}}</div>
    {{/if}}

    <div class="ul-admin-tabs">
      <button
        type="button"
        class="btn {{if (eq @controller.tab 'levels') 'btn-primary' 'btn-default'}}"
        {{on "click" (fn @controller.setTab "levels")}}
      >
        {{i18n "user_levels.admin.tabs.levels"}}
      </button>
      <button
        type="button"
        class="btn {{if (eq @controller.tab 'awards') 'btn-primary' 'btn-default'}}"
        {{on "click" (fn @controller.setTab "awards")}}
      >
        {{i18n "user_levels.admin.tabs.awards"}}
      </button>
      <button
        type="button"
        class="btn {{if (eq @controller.tab 'settings') 'btn-primary' 'btn-default'}}"
        {{on "click" (fn @controller.setTab "settings")}}
      >
        {{i18n "user_levels.admin.tabs.settings"}}
      </button>
    </div>

    {{#if (eq @controller.tab "levels")}}
      <section class="ul-card">
        <h2>{{i18n "user_levels.admin.actions.create"}}</h2>
        <p class="ul-hint">{{i18n "user_levels.admin.hints.sequence"}}</p>

        <div class="ul-admin-form">
          <label>
            {{i18n "user_levels.admin.fields.level"}}
            <input
              type="number"
              min="1"
              value={{@controller.newLevel.level}}
              {{on "input" (fn @controller.setNewLevelField "level")}}
            />
          </label>
          <label>
            {{i18n "user_levels.admin.fields.title"}}
            <input
              type="text"
              value={{@controller.newLevel.title}}
              {{on "input" (fn @controller.setNewLevelField "title")}}
            />
          </label>
          <label>
            {{i18n "user_levels.admin.fields.min_exp"}}
            <input
              type="number"
              min="0"
              value={{@controller.newLevel.min_exp}}
              {{on "input" (fn @controller.setNewLevelField "min_exp")}}
            />
          </label>
          <label>
            {{i18n "user_levels.admin.fields.color"}}
            <input
              type="text"
              value={{@controller.newLevel.color}}
              placeholder={{i18n "user_levels.admin.hints.color"}}
              {{on "input" (fn @controller.setNewLevelField "color")}}
            />
          </label>
          <div class="ul-form-field">
            <span class="ul-form-label">{{i18n "user_levels.admin.fields.icon"}}</span>
            <div class="ul-icon-picker">
              {{#if @controller.newLevel.icon_url}}
                <img
                  class="ul-icon-preview"
                  src={{@controller.newLevel.icon_url}}
                  alt=""
                />
              {{else}}
                <span class="ul-icon-preview ul-icon-preview--glyph">
                  {{dIcon @controller.newLevel.icon}}
                </span>
              {{/if}}
              <select {{on "change" (fn @controller.setNewLevelField "icon")}}>
                {{#each @controller.iconOptions as |opt|}}
                  <option
                    value={{opt.value}}
                    selected={{eq @controller.newLevel.icon opt.value}}
                  >{{opt.label}}</option>
                {{/each}}
              </select>
              <label
                class="btn btn-default btn-small ul-upload-label"
                title={{i18n "user_levels.admin.hints.upload_icon"}}
              >
                {{dIcon "upload"}}
                {{i18n "user_levels.admin.actions.upload_icon"}}
                <input
                  type="file"
                  class="ul-hidden-file"
                  accept={{@controller.acceptedIconTypes}}
                  {{on "change" @controller.pickNewLevelIcon}}
                />
              </label>
              {{#if @controller.newLevel.icon_url}}
                <button
                  type="button"
                  class="btn btn-default btn-small"
                  {{on "click" @controller.clearNewLevelIcon}}
                >
                  {{i18n "user_levels.admin.actions.clear_icon"}}
                </button>
              {{/if}}
            </div>
            <p class="ul-table-hint">{{i18n "user_levels.admin.hints.upload_icon"}}</p>
          </div>
          <label class="ul-field-wide">
            {{i18n "user_levels.admin.fields.description"}}
            <input
              type="text"
              value={{@controller.newLevel.description}}
              {{on "input" (fn @controller.setNewLevelField "description")}}
            />
          </label>
          <label class="ul-check-label">
            <input
              type="checkbox"
              checked={{@controller.newLevel.enabled}}
              {{on "change" (fn @controller.setNewLevelField "enabled")}}
            />
            {{i18n "user_levels.admin.fields.enabled"}}
          </label>
          <div class="ul-admin-form-actions">
            <button
              type="button"
              class="btn btn-primary"
              disabled={{@controller.busy}}
              {{on "click" @controller.createLevel}}
            >
              {{i18n "user_levels.admin.actions.create"}}
            </button>
          </div>
        </div>
      </section>

      <section class="ul-card" style="margin-top:16px;">
        {{#if @controller.levels.length}}
          <div class="ul-table-scroll">
            <table class="ul-admin-table">
              <thead>
                <tr>
                  <th>{{i18n "user_levels.admin.fields.level"}}</th>
                  <th>{{i18n "user_levels.admin.fields.title"}}</th>
                  <th>{{i18n "user_levels.admin.fields.min_exp"}}</th>
                  <th>{{i18n "user_levels.admin.fields.color"}}</th>
                  <th>{{i18n "user_levels.admin.fields.icon"}}</th>
                  <th>{{i18n "user_levels.admin.fields.description"}}</th>
                  <th>{{i18n "user_levels.admin.fields.enabled"}}</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {{#each @controller.levels as |level|}}
                  <tr data-level-id={{level.id}}>
                    <td><strong>LV{{level.level}}</strong></td>
                    <td>
                      <input
                        type="text"
                        value={{level.title}}
                        {{on "input" (fn @controller.setLevelField level.id "title")}}
                      />
                    </td>
                    <td>
                      <input
                        type="number"
                        min="0"
                        value={{level.min_exp}}
                        {{on "input" (fn @controller.setLevelField level.id "min_exp")}}
                      />
                    </td>
                    <td>
                      <input
                        type="text"
                        value={{level.color}}
                        {{on "input" (fn @controller.setLevelField level.id "color")}}
                      />
                    </td>
                    <td>
                      <div class="ul-icon-cell">
                        {{#if level.icon_url}}
                          <img class="ul-icon-preview" src={{level.icon_url}} alt="" />
                        {{else}}
                          <span class="ul-icon-preview ul-icon-preview--glyph">
                            {{dIcon level.icon}}
                          </span>
                        {{/if}}
                        <select
                          {{on "change" (fn @controller.setLevelField level.id "icon")}}
                        >
                          {{#each @controller.iconOptions as |opt|}}
                            <option
                              value={{opt.value}}
                              selected={{eq level.icon opt.value}}
                            >{{opt.label}}</option>
                          {{/each}}
                        </select>
                        <label
                          class="btn btn-default btn-small ul-upload-label"
                          title={{i18n "user_levels.admin.hints.upload_icon"}}
                        >
                          {{dIcon "upload"}}
                          <input
                            type="file"
                            class="ul-hidden-file"
                            accept={{@controller.acceptedIconTypes}}
                            {{on "change" (fn @controller.pickLevelIcon level)}}
                          />
                        </label>
                        {{#if level.icon_url}}
                          <button
                            type="button"
                            class="btn btn-default btn-small"
                            disabled={{@controller.busy}}
                            title={{i18n "user_levels.admin.actions.clear_icon"}}
                            {{on "click" (fn @controller.clearLevelIcon level)}}
                          >
                            {{dIcon "xmark"}}
                          </button>
                        {{/if}}
                      </div>
                    </td>
                    <td class="ul-desc-cell">
                      <input
                        type="text"
                        value={{level.description}}
                        {{on "input" (fn @controller.setLevelField level.id "description")}}
                      />
                    </td>
                    <td>
                      <input
                        type="checkbox"
                        checked={{level.enabled}}
                        {{on "change" (fn @controller.setLevelField level.id "enabled")}}
                      />
                    </td>
                    <td>
                      <div class="ul-actions">
                        <button
                          type="button"
                          class="btn btn-primary btn-small"
                          disabled={{@controller.busy}}
                          {{on "click" (fn @controller.saveLevel level)}}
                        >
                          {{i18n "user_levels.admin.actions.save"}}
                        </button>
                        <button
                          type="button"
                          class="btn btn-default btn-small"
                          disabled={{@controller.busy}}
                          {{on "click" (fn @controller.moveLevel level "up")}}
                          title={{i18n "user_levels.admin.actions.up"}}
                        >
                          {{dIcon "chevron-up"}}
                        </button>
                        <button
                          type="button"
                          class="btn btn-default btn-small"
                          disabled={{@controller.busy}}
                          {{on "click" (fn @controller.moveLevel level "down")}}
                          title={{i18n "user_levels.admin.actions.down"}}
                        >
                          {{dIcon "chevron-down"}}
                        </button>
                        <button
                          type="button"
                          class="btn btn-danger btn-small"
                          disabled={{@controller.busy}}
                          {{on "click" (fn @controller.deleteLevel level)}}
                        >
                          {{i18n "user_levels.admin.actions.delete"}}
                        </button>
                      </div>
                    </td>
                  </tr>
                {{/each}}
              </tbody>
            </table>
          </div>
        {{else}}
          <p class="ul-empty">{{i18n "user_levels.admin.empty"}}</p>
        {{/if}}
      </section>
    {{/if}}

    {{#if (eq @controller.tab "awards")}}
      <section class="ul-card">
        <h2>{{i18n "user_levels.admin.manual_award"}}</h2>
        <p class="ul-hint">{{i18n "user_levels.admin.hints.award"}}</p>

        <div class="ul-admin-form">
          <label>
            {{i18n "user_levels.admin.fields.username"}}
            <input
              type="text"
              value={{@controller.awardForm.username}}
              placeholder={{i18n "user_levels.admin.placeholder_username"}}
              {{on "input" (fn @controller.setAwardField "username")}}
            />
          </label>
          <label>
            {{i18n "user_levels.admin.fields.points"}}
            <input
              type="number"
              min="1"
              value={{@controller.awardForm.points}}
              {{on "input" (fn @controller.setAwardField "points")}}
            />
          </label>
          <label class="ul-field-wide">
            {{i18n "user_levels.admin.fields.note"}}
            <input
              type="text"
              value={{@controller.awardForm.note}}
              placeholder={{i18n "user_levels.admin.placeholder_note"}}
              {{on "input" (fn @controller.setAwardField "note")}}
            />
          </label>
          <div class="ul-admin-form-actions">
            <button
              type="button"
              class="btn btn-primary"
              disabled={{@controller.busy}}
              {{on "click" @controller.award}}
            >
              {{i18n "user_levels.admin.actions.award"}}
            </button>
          </div>
        </div>
      </section>
    {{/if}}

    {{#if (eq @controller.tab "settings")}}
      <section class="ul-card">
        <h2>{{i18n "user_levels.admin.tabs.settings"}}</h2>

        {{#unless @controller.settings.discourse_gamification_enabled}}
          <p class="ul-warn">{{i18n "user_levels.admin.gamification_off"}}</p>
        {{/unless}}

        <div class="ul-stats">
          <div class="ul-stat">
            <span>{{i18n "user_levels.admin.stats.levels"}}</span>
            <strong>{{@controller.stats.levels}}</strong>
          </div>
          <div class="ul-stat">
            <span>{{i18n "user_levels.admin.stats.users"}}</span>
            <strong>{{@controller.stats.users_with_state}}</strong>
          </div>
          <div class="ul-stat">
            <span>{{i18n "user_levels.admin.stats.awards"}}</span>
            <strong>{{@controller.stats.awards}}</strong>
          </div>
          <div class="ul-stat">
            <span>{{i18n "user_levels.admin.stats.exp"}}</span>
            <strong>{{@controller.stats.exp_total}}</strong>
          </div>
        </div>
      </section>
    {{/if}}
  </div>
</template>;