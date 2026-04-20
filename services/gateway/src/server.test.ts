import { app } from "./server.js";

describe("gateway healthz", () => {
  afterAll(async () => {
    await app.close();
  });

  it("GET /healthz → 200 ok", async () => {
    const resp = await app.inject({ method: "GET", url: "/healthz" });
    expect(resp.statusCode).toBe(200);
    expect(resp.json()).toEqual({ status: "ok", service: "gateway" });
  });
});
