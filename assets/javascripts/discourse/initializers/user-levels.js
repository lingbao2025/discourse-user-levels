import { apiInitializer } from "discourse/lib/api";
import { customSectionLinks } from "discourse/lib/sidebar/custom-community-section-links";
import { i18n } from "discourse-i18n";
import UserLevelBadge from "discourse/plugins/discourse-user-levels/discourse/components/user-level-badge";

const LINK_NAME = "user-levels";

// The section-link registry is a module-level array that is not cleared between
// boots, so registering again would stack duplicate sidebar entries (each copy
// rendered, only the last one interactive). Skip when the link already exists.
function alreadyRegistered() {
  return customSectionLinks.some((klass) => {
    try {
      return klass?.prototype?.name === LINK_NAME;
    } catch {
      return false;
    }
  });
}

// Discourse removes plugin APIs between releases. An initializer that throws
// during boot takes the whole app down, so every API this plugin touches is
// guarded: a missing API degrades one feature instead of breaking the site.
function hasApi(api, name) {
  return typeof api?.[name] === "function";
}

export default apiInitializer("1.8.0", (api) => {
  const siteSettings = api.container.lookup("service:site-settings");
  if (!siteSettings.user_levels_enabled) {
    return;
  }

  if (hasApi(api, "addCommunitySectionLink") && !alreadyRegistered()) {
    api.addCommunitySectionLink({
      name: LINK_NAME,
      href: "/user-levels",
      title: i18n("user_levels.title"),
      text: i18n("user_levels.title"),
      icon: "medal",
    });
  }

  if (
    hasApi(api, "addPosterIcons") &&
    siteSettings.user_levels_display_in_posts
  ) {
    api.addPosterIcons((_cfs, post) => {
      const level = post?.user_level;
      if (!level || !level.level) {
        return;
      }

      return {
        icon: level.icon || "star",
        text: `LV${level.level} · ${level.title}`,
        className: "user-level-poster-badge",
        title: `LV${level.level} · ${level.title}`,
      };
    });
  }

  // Level badge inside the user card (shown on avatar/username hover).
  if (hasApi(api, "renderInOutlet")) {
    api.renderInOutlet("user-card-after-username", UserLevelBadge);
  }
});