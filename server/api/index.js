import { handleRequest } from "../lib/server.js";

export const config = {
  api: {
    bodyParser: false,
  },
};

export default function handler(req, res) {
  const url = new URL(req.url ?? "/", `https://${req.headers.host ?? "localhost"}`);
  const route = url.searchParams.get("path");

  if (route !== null) {
    url.pathname = route === "__root__" ? "/" : `/${route}`;
    url.searchParams.delete("path");
    req.url = `${url.pathname}${url.search}`;
  }

  return handleRequest(req, res);
}
