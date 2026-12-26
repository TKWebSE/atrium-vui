import {defineConfig} from "vite";
import {resolve} from "node:path";
export default defineConfig({build:{rollupOptions:{input:{room:resolve("index.html"),debug:resolve("debug.html")}}}});
