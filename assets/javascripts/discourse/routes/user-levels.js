import DiscourseRoute from "discourse/routes/discourse";
import { ajax } from "discourse/lib/ajax";
import { service } from "@ember/service";

export default class UserLevelsRoute extends DiscourseRoute {
  @service router;

  beforeModel() {
    if (!this.currentUser) {
      return this.router.transitionTo("login");
    }
  }

  async model() {
    const summary = await ajax("/user-levels/api/summary").catch(() => null);
    return { summary: summary || {} };
  }

  setupController(controller, model) {
    super.setupController(controller, model);
    controller.loadData(model);
  }
}
