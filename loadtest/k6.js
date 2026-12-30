import http from "k6/http";
import { check, sleep } from "k6";

const HOST = __ENV.HOST || "localhost";
const CATALOG = `http://${HOST}:8001`;
const APPOINTMENTS = `http://${HOST}:8002`;

export const options = {
  scenarios: {
    carga: {
      executor: "ramping-vus",
      startVUs: 0,
      stages: [
        { duration: "30s", target: 20 },
        { duration: "1m", target: 20 },
        { duration: "30s", target: 100 },
        { duration: "1m", target: 100 },
        { duration: "30s", target: 300 },
        { duration: "1m", target: 300 },
        { duration: "30s", target: 0 },
      ],
    },
  },
  thresholds: {
    http_req_failed: ["rate<0.01"],
    http_req_duration: ["p(95)<500", "p(99)<1000"],
  },
  summaryTrendStats: ["avg", "min", "med", "max", "p(90)", "p(95)", "p(99)"],
};

const QUOTE = JSON.stringify({
  service_id: "manicura-biab",
  extras: [{ extra_id: "francesa" }, { extra_id: "diseno", nails: 2 }],
});

export default function () {
  const responses = http.batch([
    ["GET", `${CATALOG}/services`, null, { tags: { name: "catalog_services" } }],
    ["POST", `${CATALOG}/quote`, QUOTE, { headers: { "Content-Type": "application/json" }, tags: { name: "catalog_quote" } }],
    ["GET", `${APPOINTMENTS}/technicians`, null, { tags: { name: "appointments_technicians" } }],
    ["GET", `${APPOINTMENTS}/availability?date=2027-01-11&duration=60`, null, { tags: { name: "appointments_availability" } }],
  ]);
  for (const response of responses) {
    check(response, { "status 200": (r) => r.status === 200 });
  }
  sleep(1);
}
