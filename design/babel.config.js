module.exports = (api) => ({
  presets: api.env("test")
    ? [["@babel/preset-env", { targets: { node: "current" } }]]
    : ["@vue/cli-plugin-babel/preset"],
});
