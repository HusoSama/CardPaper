const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

function load(file) {
    const context = vm.createContext({});
    vm.runInContext(fs.readFileSync(path.join(__dirname, "..", file), "utf8"), context);
    return context;
}

const config = load("services/ConfigParser.js");
const query = load("backends/AwwwQuery.js");

test("loads the distributed config", () => {
    const settings = config.validate(config.parse(fs.readFileSync(path.join(__dirname, "../config/cardpaper.conf"), "utf8")));
    assert.equal(typeof settings.general.loop, "boolean");
    assert.equal(settings.backend.namespace, "");
    assert.equal(settings.animations.duration, 350);
});

test("validates invalid types, ranges and transition names independently", () => {
    const settings = config.validate(config.parse(`general {
        wallpaper_path = 123 = # photos
        recursive_scan = 0
        live_preview = false
    }
    cards {
        width = 0
        selected_scale = 1.75
        visible_count = 1024
    }
    backend {
        namespace = preview/invalid
        transition_type = bogus
        transition_duration = Infinity
    }`));
    assert.equal(settings.general.wallpaper_path, "123 = # photos");
    assert.equal(settings.general.recursive_scan, true);
    assert.equal(settings.general.live_preview, false);
    assert.equal(settings.cards.width, 240);
    assert.equal(settings.cards.selected_scale, 1.75);
    assert.equal(settings.cards.visible_count, 5);
    assert.equal(settings.backend.namespace, "");
    assert.equal(settings.backend.transition_type, "fade");
    assert.equal(settings.backend.transition_duration, 350);
});

test("configures backdrop visibility and independent container margins", () => {
    const settings = config.validate(config.parse(`appearance {
        background_visible = false
        blur_border = false
        container_left_margin = 120
        container_right_margin = -5
    }`));
    assert.equal(settings.appearance.background_visible, false);
    assert.equal(settings.appearance.background_border, false);
    assert.equal(settings.appearance.container_left_margin, 120);
    assert.equal(settings.appearance.container_right_margin, 0);
    assert.equal(config.validate({}).appearance.background_visible, true);
});

test("reads CRLF and repeated sections, preserving unknown settings", () => {
    const settings = config.validate(config.parse("backend {\r\nnamespace = 123\r\n}\r\nbackend {\r\nprovider = awww\r\n}"));
    assert.equal(settings.backend.namespace, "123");
    assert.equal(settings.backend.provider, "awww");
    assert.equal(config.validate(config.parse("malformed")).general.loop, vm.runInContext("defaults.general.loop", config));
    assert.equal(config.parse("__proto__ {\nkey = value\n}").__proto__.key, "value");
    assert.equal({}.key, undefined);
});

test("uses only the selected monitor and preserves path characters", () => {
    const image = "/wallpapers/sea #1 %\n.png";
    const response = JSON.stringify({ "": [
        { name: "DP-2", displaying: { image: "/wallpapers/other.png" } },
        { name: "DP-1", displaying: { image } },
        { name: "HDMI-A-1", displaying: { color: "abc123" } },
    ] });
    assert.equal(query.findOutput(response, "DP-1").image, image);
    assert.equal(query.findOutput(response, "HDMI-A-1").color, "abc123");
    assert.equal(query.findOutput(response, "DP-3"), null);
});

test("rejects malformed, unknown and ambiguous daemon state", () => {
    assert.equal(query.findOutput("socket error", "DP-1"), null);
    assert.equal(query.findOutput('{"one":[{"name":"DP-1","displaying":{"image":"relative.png"}}]}', "DP-1"), null);
    assert.equal(query.findOutput('{"one":[{"name":"DP-1","displaying":{"color":"bad"}}]}', "DP-1"), null);
    const entry = { name: "DP-1", displaying: { color: "000000" } };
    assert.equal(query.findOutput(JSON.stringify({ one: [entry], two: [entry] }), "DP-1"), null);
});
