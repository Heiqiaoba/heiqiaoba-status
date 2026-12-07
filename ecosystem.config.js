module.exports = {
    apps: [
        {
            name: "heiqiaoba-status",
            script: "node",
            args: "--run start-server",
            interpreter: "none",
            cwd: __dirname,
        },
    ],
};
