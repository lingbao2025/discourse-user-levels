import { withPluginApi } from "discourse/lib/plugin-api";

// Discourse removes plugin APIs between releases; an initializer that throws
// during boot takes the whole app down. Guard every API used here.
function hasApi(api, name) {
  return typeof api?.[name] === "function";
}

export default {
  name: "discourse-user-levels-admin-plugin-configuration-nav",

  initialize(container) {
    const currentUser = container.lookup("service:current-user");
    if (!currentUser || !currentUser.admin) {
      return;
    }

    withPluginApi((api) => {
      if (hasApi(api, "setAdminPluginIcon")) {
        api.setAdminPluginIcon("discourse-user-levels", "medal");
      }

      if (hasApi(api, "addAdminPluginConfigurationNav")) {
        api.addAdminPluginConfigurationNav("discourse-user-levels", [
          {
            label: "user_levels.admin.manage",
            route: "adminPlugins.show.user-levels-manage",
          },
        ]);
      }
    });
  },
};