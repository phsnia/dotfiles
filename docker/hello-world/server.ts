// @ts-ignore
const appName = Bun.env.APP_NAME || "Bun Server";
// @ts-ignore
const port = Number(Bun.env.PORT || 3000);
// @ts-ignore
const nodeEnv = Bun.env.NODE_ENV || "production";

// @ts-ignore
const server = Bun.serve({
  port: port,
  hostname: "0.0.0.0",

  fetch(req: any) {
    const url = new URL(req.url);

    if (url.pathname === "/") {
      return Response.json({
        message: `Hello World from ${appName}!`,
        environment: nodeEnv,
        port,
      });
    }

    return new Response("Not Found", { status: 404 });
  },
});

console.log(`Server running at http://localhost:${server.port}`);