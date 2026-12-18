import Controller from "@ember/controller";
import { action } from "@ember/object";
import { tracked } from "@glimmer/tracking";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";

const BASE_URL = "/admin/plugins/discourse-user-levels";

const ICONS = [
  { value: "star", label: "star" },
  { value: "medal", label: "medal" },
  { value: "award", label: "award" },
  { value: "trophy", label: "trophy" },
  { value: "crown", label: "crown" },
  { value: "fire", label: "fire" },
  { value: "gift", label: "gift" },
  { value: "tag", label: "tag" },
  { value: "user", label: "user" },
  { value: "users", label: "users" },
  { value: "list", label: "list" },
];

const ACCEPTED_ICON_TYPES = ".png,.jpg,.jpeg,.webp,.svg,.gif";
const MAX_ICON_SIZE_KB = 512;

function blankAward() {
  return { username: "", points: 10, note: "" };
}

function numberOrZero(value) {
  const num = Number(value || 0);
  return Number.isNaN(num) ? 0 : num;
}

export default class AdminPluginsShowUserLevelsManageController extends Controller {
  @tracked tab = "levels";
  @tracked levels = [];
  @tracked settings = {};
  @tracked stats = {};
  @tracked awardForm = blankAward();
  @tracked newLevel = {
    level: 0,
    title: "",
    min_exp: 0,
    color: "#7c3aed",
    icon: "star",
    icon_upload_id: null,
    icon_url: null,
    description: "",
    enabled: true,
  };
  @tracked busy = false;
  @tracked uploadingLevelId = null;
  @tracked notice = null;
  @tracked errorNotice = null;

  get iconOptions() {
    return ICONS;
  }

  get acceptedIconTypes() {
    return ACCEPTED_ICON_TYPES;
  }

  loadData(model) {
    const data = model || {};
    this.levels = [...(data.levels || [])];
    this.settings = { ...(data.settings || {}) };
    this.stats = { ...(data.stats || {}) };
    this.newLevel = this.blankLevel();
    this.awardForm = blankAward();
    this.notice = null;
    this.errorNotice = null;
  }

  blankLevel() {
    const maxLevel = this.levels.reduce((max, item) => Math.max(max, item.level), 0);
    return {
      level: maxLevel + 1,
      title: "",
      min_exp: 0,
      color: "#7c3aed",
      icon: "star",
      icon_upload_id: null,
      icon_url: null,
      description: "",
      enabled: true,
    };
  }

  async reloadData() {
    const data = await ajax(`${BASE_URL}/data`).catch(() => ({
      levels: [],
      settings: {},
      stats: {},
    }));
    this.levels = data?.levels || [];
    this.settings = data?.settings || {};
    this.stats = data?.stats || {};
  }

  flash(text) {
    this.errorNotice = null;
    this.notice = { type: "success", text };
  }

  fail(error, fallbackKey) {
    this.notice = null;
    this.errorNotice = error?.message || i18n(fallbackKey);
  }

  showError(message) {
    this.notice = null;
    this.errorNotice = message;
  }

  @action
  setTab(tab) {
    this.tab = tab;
    this.notice = null;
    this.errorNotice = null;
  }

  readFieldValue(field, event) {
    const target = event.target;
    return target.type === "checkbox" ? target.checked : target.value;
  }

  @action
  setLevelField(id, field, event) {
    const value = this.readFieldValue(field, event);
    this.levels = this.levels.map((row) =>
      row.id === id ? { ...row, [field]: value } : row
    );
  }

  @action
  setNewLevelField(field, event) {
    this.newLevel = { ...this.newLevel, [field]: this.readFieldValue(field, event) };
  }

  @action
  setAwardField(field, event) {
    this.awardForm = { ...this.awardForm, [field]: this.readFieldValue(field, event) };
  }

  @action
  async refresh() {
    await this.reloadData();
    this.flash(i18n("user_levels.admin.saved"));
  }

  // ------------------------------------------------------------ icon upload

  async uploadIconFile(file) {
    if (!file) {
      return null;
    }

    if (file.size > MAX_ICON_SIZE_KB * 1024) {
      this.showError(
        i18n("user_levels.admin.errors.icon_too_big", { size: MAX_ICON_SIZE_KB })
      );
      return null;
    }

    const formData = new FormData();
    formData.append("file", file);
    formData.append("upload_type", "user_level_icon");

    try {
      const response = await ajax("/uploads.json", {
        type: "POST",
        data: formData,
        processData: false,
        contentType: false,
      });

      // /uploads.json returns the upload object directly ({ id, url, ... });
      // keep the .upload fallback for older/newer response wrappers.
      const upload = response?.upload || response;
      if (!upload?.id) {
        this.showError(i18n("user_levels.admin.errors.icon_upload_failed"));
        return null;
      }

      return { id: upload.id, url: upload.url };
    } catch (error) {
      popupAjaxError(error);
      return null;
    }
  }

  @action
  async pickNewLevelIcon(event) {
    const input = event.target;
    const file = input.files?.[0];
    input.value = "";
    if (!file || this.uploadingLevelId) {
      return;
    }

    this.uploadingLevelId = "new";
    this.errorNotice = null;
    try {
      const upload = await this.uploadIconFile(file);
      if (upload) {
        this.newLevel = {
          ...this.newLevel,
          icon_upload_id: upload.id,
          icon_url: upload.url,
        };
        this.flash(i18n("user_levels.admin.icon_uploaded"));
      }
    } finally {
      this.uploadingLevelId = null;
    }
  }

  @action
  clearNewLevelIcon() {
    this.newLevel = { ...this.newLevel, icon_upload_id: null, icon_url: null };
  }

  @action
  async pickLevelIcon(level, event) {
    const input = event.target;
    const file = input.files?.[0];
    input.value = "";
    if (!file || this.uploadingLevelId) {
      return;
    }

    this.uploadingLevelId = level.id;
    this.errorNotice = null;
    try {
      const upload = await this.uploadIconFile(file);
      if (!upload) {
        return;
      }

      // Persist immediately: an uploaded icon only becomes the level icon once
      // the level row references it.
      await ajax(`${BASE_URL}/levels/${level.id}`, {
        type: "PUT",
        data: { icon_upload_id: upload.id },
      });
      await this.reloadData();
      this.flash(i18n("user_levels.admin.icon_uploaded"));
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.uploadingLevelId = null;
    }
  }

  @action
  async clearLevelIcon(level) {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.errorNotice = null;
    try {
      await ajax(`${BASE_URL}/levels/${level.id}`, {
        type: "PUT",
        data: { icon_upload_id: "" },
      });
      await this.reloadData();
      this.flash(i18n("user_levels.admin.icon_cleared"));
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busy = false;
    }
  }

  // ------------------------------------------------------------ level CRUD

  @action
  async createLevel() {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = null;
    this.errorNotice = null;

    try {
      await ajax(`${BASE_URL}/levels`, {
        type: "POST",
        data: {
          level: Number(this.newLevel.level || 0),
          title: this.newLevel.title,
          min_exp: numberOrZero(this.newLevel.min_exp),
          color: this.newLevel.color,
          icon: this.newLevel.icon,
          icon_upload_id: this.newLevel.icon_upload_id || "",
          description: this.newLevel.description,
          enabled: !!this.newLevel.enabled,
        },
      });
      await this.reloadData();
      this.newLevel = this.blankLevel();
      this.flash(i18n("user_levels.admin.created"));
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busy = false;
    }
  }

  @action
  async saveLevel(level) {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = null;
    this.errorNotice = null;

    try {
      await ajax(`${BASE_URL}/levels/${level.id}`, {
        type: "PUT",
        data: {
          title: level.title,
          min_exp: numberOrZero(level.min_exp),
          color: level.color,
          icon: level.icon,
          description: level.description,
          enabled: !!level.enabled,
        },
      });
      await this.reloadData();
      this.flash(i18n("user_levels.admin.saved"));
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busy = false;
    }
  }

  @action
  async deleteLevel(level) {
    // eslint-disable-next-line no-alert
    const ok = window.confirm(
      i18n("user_levels.admin.confirm_delete", { title: level.title })
    );
    if (!ok) {
      return;
    }
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = null;
    this.errorNotice = null;

    try {
      await ajax(`${BASE_URL}/levels/${level.id}`, { type: "DELETE" });
      await this.reloadData();
      this.flash(i18n("user_levels.admin.deleted"));
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busy = false;
    }
  }

  @action
  async moveLevel(level, direction) {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = null;
    this.errorNotice = null;

    try {
      await ajax(`${BASE_URL}/levels/${level.id}/move`, {
        type: "POST",
        data: { direction },
      });
      await this.reloadData();
      this.flash(i18n("user_levels.admin.moved"));
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busy = false;
    }
  }

  @action
  async award() {
    if (this.busy) {
      return;
    }
    this.busy = true;
    this.notice = null;
    this.errorNotice = null;

    try {
      const result = await ajax(`${BASE_URL}/award`, {
        type: "POST",
        data: {
          username: this.awardForm.username,
          points: Number(this.awardForm.points || 0),
          note: this.awardForm.note,
        },
      });
      this.awardForm = blankAward();
      await this.reloadData();
      this.flash(result?.message || i18n("user_levels.admin.saved"));
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busy = false;
    }
  }
}