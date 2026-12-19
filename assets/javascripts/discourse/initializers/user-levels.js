import { apiInitializer } from "discourse/lib/api";
import { customSectionLinks } from "discourse/lib/sidebar/custom-community-section-links";
import { i18n } from "discourse-i18n";
import PostLevelBadge from "discourse/plugins/discourse-user-levels/discourse/components/post-level-badge";
import UserLevelBadge from "discourse/plugins/discourse-user-levels/discourse/components/user-level-badge";
import UserLevelProgress from "discourse/plugins/discourse-user-levels/discourse/components/user-level-progress";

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

  // Level badge in the post author line, rendered right after the username /
  // title inside `.names`. The legacy `addPosterIcons` transformer only
  // understands Font Awesome glyphs / emoji, so custom uploaded icons cannot
  // go through it.
  //
  // `post-meta-data-poster-name` is a standard outlet whose block carries the
  // username markup: registering a plain connector on it replaces that block.
  // Its `__after` sub-outlet is rendered after the block instead, which is
  // exactly where the badge belongs.
  if (
    siteSettings.user_levels_display_in_posts &&
    hasApi(api, "renderAfterWrapperOutlet")
  ) {
    api.renderAfterWrapperOutlet("post-meta-data-poster-name", PostLevelBadge);
  }

  // Level badge inside the user card (shown on avatar/username hover).
  if (hasApi(api, "renderInOutlet")) {
    api.renderInOutlet("user-card-after-username", UserLevelBadge);

    // LVx -> LVx+1 progress bar in the user card, next to the join date.
    // `user-card-metadata` is a plain outlet with no block, so a connector
    // there is additive and never replaces core markup.
    api.renderInOutlet("user-card-metadata", UserLevelProgress);
  }
});
