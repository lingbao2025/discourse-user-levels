import Controller from "@ember/controller";
import { action } from "@ember/object";
import { tracked } from "@glimmer/tracking";
import { ajax } from "discourse/lib/ajax";
import { i18n } from "discourse-i18n";

const DEFAULT_COLOR = "#6b7280";
const DEFAULT_ICON = "star";

const EMPTY_SUMMARY = {
  enabled: true,
  gamification_enabled: false,
  exp_total: 0,
  current_level: null,
  next_level: null,
  progress: 0,
  max_level: false,
  levels: [],
  recent_awards: [],
};

function awardLabel(award) {
  if (!award) {
    return "";
  }
  if (award.description) {
    return award.description;
  }
  if (award.source === "checkin") {
    return i18n("user_levels.checkin");
  }
  return i18n("user_levels.manual");
}

export default class UserLevelsController extends Controller {
  @tracked summary = { ...EMPTY_SUMMARY };
  @tracked loading = false;

  get current() {
    return this.summary?.current_level || null;
  }

  get currentColor() {
    return this.current?.color || DEFAULT_COLOR;
  }

  get hasCustomIcon() {
    return !!this.current?.icon_url;
  }

  // Built-in icon levels keep the solid level color pill; uploaded icons are
  // shown as-is (no background) with dark text for contrast.
  get heroBadgeClass() {
    return this.hasCustomIcon
      ? "ul-hero-badge ul-hero-badge--custom"
      : "ul-hero-badge";
  }

  get heroBadgeStyle() {
    return this.hasCustomIcon
      ? ""
      : `background: ${this.currentColor}; color: #fff`;
  }

  get nextLevel() {
    return this.summary?.next_level || null;
  }

  get expToNext() {
    const next = this.nextLevel;
    if (!next) {
      return 0;
    }
    return Math.max(0, next.min_exp - (this.summary?.exp_total || 0));
  }

  get progressPercent() {
    return Math.max(0, Math.min(100, Number(this.summary?.progress || 0)));
  }

  // Each level carries everything the template needs, so the template never
  // has to call a controller method (not allowed in strict GJS templates).
  get levels() {
    const current = this.current;
    return (this.summary?.levels || []).map((level) => {
      const isCurrent = !!current && current.id === level.id;
      return {
        ...level,
        color: level.color || DEFAULT_COLOR,
        icon: level.icon || DEFAULT_ICON,
        isCurrent,
        isReached: !!current && level.min_exp <= (current.min_exp || 0),
      };
    });
  }

  get recentAwards() {
    return (this.summary?.recent_awards || []).map((award) => ({
      ...award,
      label: awardLabel(award),
    }));
  }

  get hasLevels() {
    return this.levels.length > 0;
  }

  loadData(model) {
    const summary = model?.summary;
    this.summary = {
      ...EMPTY_SUMMARY,
      ...(summary && Object.keys(summary).length ? summary : {}),
    };
  }

  @action
  async refresh() {
    this.loading = true;
    try {
      const summary = await ajax("/user-levels/api/summary").catch(() => null);
      if (summary) {
        this.summary = { ...EMPTY_SUMMARY, ...summary };
      }
    } finally {
      this.loading = false;
    }
  }
}