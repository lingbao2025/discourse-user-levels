export default {
  resource: "admin.adminPlugins.show",
  path: "/plugins",
  map() {
    this.route("user-levels-manage", { path: "user-levels-manage" });
  },
};
