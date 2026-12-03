// Prueba de carga controlada contra la VM propia (no usar contra servicios de terceros).
// Uso: k6 run -e BASE=http://<host> --summary-export resumen.json carga.js
import http from 'k6/http';
import { check, group, sleep } from 'k6';
import { Trend } from 'k6/metrics';

const BASE = __ENV.BASE || 'http://gestor-devops-diegue83.northcentralus.cloudapp.azure.com';
const API = `${BASE}:8081`;
const WEB = `${BASE}:8080`;

const latenciaApi = new Trend('latencia_api', true);
const latenciaWeb = new Trend('latencia_web', true);

export const options = {
  scenarios: {
    usuarios: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '1m', target: 10 },  // calentamiento
        { duration: '1m', target: 20 },  // subida a la carga objetivo
        { duration: '3m', target: 20 },  // carga sostenida
        { duration: '30s', target: 0 },  // bajada
      ],
      gracefulRampDown: '15s',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],          // menos de 1 % de errores
    http_req_duration: ['p(95)<800'],        // p95 global menor a 800 ms
    latencia_api: ['p(95)<500'],
    latencia_web: ['p(95)<1000'],
    checks: ['rate>0.99'],
  },
  summaryTrendStats: ['avg', 'min', 'med', 'p(90)', 'p(95)', 'p(99)', 'max'],
};

const ENDPOINTS_API = ['/proyectos', '/tareas', '/usuarios', '/comentarios', '/asignaciones'];

export default function () {
  group('API REST', () => {
    for (const ruta of ENDPOINTS_API) {
      const r = http.get(`${API}${ruta}`, { tags: { capa: 'api', ruta } });
      latenciaApi.add(r.timings.duration);
      check(r, { [`API ${ruta} 200`]: (x) => x.status === 200 });
    }
  });

  group('Frontend', () => {
    const r = http.get(`${WEB}/`, { tags: { capa: 'web', ruta: '/' } });
    latenciaWeb.add(r.timings.duration);
    check(r, { 'web / 200': (x) => x.status === 200 });
  });

  sleep(1);
}
