import DiscourseRoute from "discourse/routes/discourse";
import { ajax } from "discourse/lib/ajax";

export default class AdminPluginsShowUserLevelsManage extends DiscourseRoute {
  model() {
    return ajax("/admin/plugins/discourse-user-levels/data").catch(() => ({
      levels: [],
      settings: {},
      stats: {},
    }));
  }

  setupController(controller, model) {
    super.setupController(controller, model);
    controller.loadData(model);
  }
}
