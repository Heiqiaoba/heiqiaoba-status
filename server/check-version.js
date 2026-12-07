const { setSetting, setting } = require("./util");
const axios = require("axios");
const compareVersions = require("compare-versions");
const { log } = require("../src/util");

exports.version = require("../package.json").version;
exports.latestVersion = null;

// How much time in ms to wait between update checks
const UPDATE_CHECKER_INTERVAL_MS = 1000 * 60 * 60 * 48;
// HeiQiaoBa Status: 从自有 GitHub 仓库的 releases 获取版本，不再依赖上游版本服务。
// releases/latest 返回的 JSON 中 tag_name 形如 "v3.0.0-heiqiaoba.1"，需转换为版本号。
const UPDATE_CHECKER_LATEST_VERSION_URL = "https://api.github.com/repos/Heiqiaoba/heiqiaoba-status/releases/latest";

let interval;

exports.startInterval = () => {
    let check = async () => {
        if ((await setting("checkUpdate")) === false) {
            return;
        }

        log.debug("update-checker", "Retrieving latest versions");

        try {
            const res = await axios.get(UPDATE_CHECKER_LATEST_VERSION_URL, {
                headers: { "User-Agent": "HeiQiaoBa-Status" },
            });

            // GitHub releases/latest 返回 { tag_name: "v3.0.0-heiqiaoba.1", ... }
            // compare-versions 只接受正则版本号，故取前段 x.y.z 并去掉 tag 前缀 v。
            const tag = res.data.tag_name || "";
            const match = tag.match(/(\d+\.\d+\.\d+)/);
            if (match) {
                const latest = match[1];

                // For debug
                if (process.env.TEST_CHECK_VERSION === "1") {
                    exports.latestVersion = "1000.0.0";
                    return;
                }

                // 只有在本地版本严格落后时才提示；同名 fork 版本号不会被误判
                if (compareVersions.compare(latest, exports.version, ">")) {
                    exports.latestVersion = latest;
                }
            }
        } catch (_) {
            log.info("update-checker", "Failed to check for new versions");
        }
    };

    check();
    interval = setInterval(check, UPDATE_CHECKER_INTERVAL_MS);
};

/**
 * Enable the check update feature
 * @param {boolean} value Should the check update feature be enabled?
 * @returns {Promise<void>}
 */
exports.enableCheckUpdate = async (value) => {
    await setSetting("checkUpdate", value);

    clearInterval(interval);

    if (value) {
        exports.startInterval();
    }
};

exports.socket = null;
