import json, html, os
D = os.path.dirname(os.path.abspath(__file__))
data = json.load(open(os.path.join(D, 'testrail_cases.json'), encoding='utf-8'))
src = open(os.path.join(D, 'informe', 'informe.html'), encoding='utf-8').read()
e = html.escape
PRI = {1: 'Low', 2: 'Medium', 3: 'High', 4: 'Critical'}

# ---------------------------------------------------------------- TestRail
rows = []
tot = auto = parc = 0
for i, s in enumerate(data['suites'], 1):
    cases = [c for sec in s['sections'] for c in sec['cases']]
    a = sum(c[5].startswith('Autom') for c in cases)
    p = sum(c[5] == 'Parcial' for c in cases)
    tot += len(cases); auto += a; parc += p
    rows.append(f"<tr><td><b>{e(s['name'])}</b></td><td>{e(s['description'])}</td>"
                f"<td>{', '.join(e(x['name']) for x in s['sections'])}</td>"
                f"<td style='text-align:center'>{len(cases)}</td><td style='text-align:center'>{a} / {p} / {len(cases)-a-p}</td></tr>")
suites_tbl = ("<table><thead><tr><th style='width:21%'>Test Suite</th><th>Descripción</th><th style='width:20%'>Secciones</th>"
              "<th style='width:7%'>Casos</th><th style='width:13%'>Auto / Parcial / Manual</th></tr></thead><tbody>"
              + ''.join(rows) +
              f"<tr><td colspan='3'><b>Total</b></td><td style='text-align:center'><b>{tot}</b></td>"
              f"<td style='text-align:center'><b>{auto} / {parc} / {tot-auto-parc}</b></td></tr></tbody></table>")

case_blocks = []
for s in data['suites']:
    r = []
    for sec in s['sections']:
        r.append(f"<tr><td colspan='6' style='background:#f4ede6;font-weight:600'>Sección: {e(sec['name'])}</td></tr>")
        for c in sec['cases']:
            steps = '<br>'.join(e(x) for x in c[3].split('\n'))
            r.append(f"<tr><td><b>{c[0]}</b></td><td>{e(c[1])}<br><small style='color:#666'>Pre: {e(c[2])}</small></td>"
                     f"<td>{steps}</td><td>{e(c[4])}</td><td>{PRI[c[7]]}<br><small>{e(c[6])}</small></td><td>{e(c[5])}</td></tr>")
    case_blocks.append(f"<h3>{e(s['name'])}</h3><table><thead><tr><th style='width:8%'>ID</th><th style='width:22%'>Título</th>"
                       "<th style='width:26%'>Pasos</th><th>Resultado esperado</th><th style='width:10%'>Prioridad / Ref.</th>"
                       "<th style='width:11%'>Ejecución</th></tr></thead><tbody>" + ''.join(r) + "</tbody></table>")

testrail = f"""
<p><b>TestRail</b> es la herramienta de gestión de pruebas donde se registran los casos del plan, se agrupan en suites y se ejecutan en <i>test runs</i>. Para AdoPet se definió un proyecto <b>AdoPet</b> en modo <i>multiple test suites</i>: una suite por área funcional, con secciones dentro de cada una y los 30 casos del plan (CP-001 a CP-030). Cada caso lleva título, precondiciones, pasos, resultado esperado, tipo, prioridad, referencia al requisito (RF/RNF) y si está automatizado.</p>

<h2>4.1 Estructura del proyecto</h2>
<pre style="white-space:pre">Proyecto: AdoPet  (multiple test suites)
├── S1 - Autenticación y registro
│     ├── Inicio de sesión ............ 7 casos
│     └── Registro de cuenta .......... 4 casos
├── S2 - Catálogo y búsqueda
│     ├── Catálogo .................... 2 casos
│     └── Búsqueda y filtrado ......... 4 casos
├── S3 - Adopciones, visitas y chat
│     ├── Solicitudes de adopción ..... 4 casos
│     └── Visitas y chat .............. 2 casos
├── S4 - Donaciones
│     └── Donaciones .................. 2 casos
├── S5 - Gestión del refugio
│     └── Mascotas del refugio ........ 3 casos
└── S6 - Seguridad y permisos
      └── Permisos por rol ............ 2 casos
Test run planificado: «Regresión v1.0.0» (6 suites; Chrome, Edge y Android)</pre>

<h2>4.2 Test Suites</h2>
{suites_tbl}
<p>Prioridades: <b>Critical</b> para lo que bloquea el resto (iniciar sesión, adoptar, permisos), <b>High</b> para funciones principales con alternativa, <b>Medium/Low</b> para validaciones de formulario y comodidad. Los casos marcados «Automatizada (BDD)» tienen un escenario Gherkin equivalente que corre en Jenkins (sección 5); los «Parcial» tienen automatizada la lógica de dominio pero requieren Supabase real para el flujo completo.</p>

<div class="note"><b>Capturas de TestRail pendientes.</b> La cuenta de prueba (trial) de TestRail aún no está creada, por lo que esta sección no incluye capturas de la herramienta. Los casos están listos para importar: <code>docs/testrail/S1…S6-*.csv</code>, un archivo por suite, con las columnas <i>Section, Title, Preconditions, Steps, Expected Result, Type, Priority, References</i> (TestRail → Test Cases → <i>Import Cases → From CSV</i>). Tras importarlos se añaden aquí las capturas del árbol de suites, un caso abierto y el test run.</div>

<h2>4.3 Test Cases</h2>
{''.join(case_blocks)}
"""

# ---------------------------------------------------------------- Jenkins
jenkins = """
<p>La integración continua corre en un <b>Jenkins 2.580.2 local</b> (servicio de Windows). El repositorio <code>github.com/DiegoVZ1305/adopet</code> tiene dos pipelines declarativos, uno por job, a propósito separados:</p>
<table>
<thead><tr><th style="width:15%">Job</th><th style="width:22%">Definición</th><th>Qué hace</th><th style="width:20%">Si algo falla</th></tr></thead>
<tbody>
<tr><td><b>Adopet-CI</b></td><td><code>Jenkinsfile</code></td><td>Entorno → Limpieza (opcional) → Dependencias → <code>flutter analyze</code> → Formato (aviso) → Pruebas unitarias (JUnit) → APK Android → Web. Al terminar dispara Adopet-BDD.</td><td>Rojo (FAILURE)</td></tr>
<tr><td><b>Adopet-BDD</b></td><td><code>ci/jenkins/Jenkinsfile.bdd</code></td><td>Dependencias → Generar escenarios (<code>build_runner</code>) → Ejecutar escenarios (<code>flutter test --tags bdd</code>) → Reportes Cucumber JSON + HTML + JUnit.</td><td>Amarillo (UNSTABLE) si cae un escenario</td></tr>
</tbody>
</table>
<pre style="white-space:pre">Adopet-CI   entorno → pub get → analyze → formato → unitarias → APK → web
                                                                     │
               post { always }: build job: 'Adopet-BDD', wait: false │
                                                                     ▼
Adopet-BDD  pub get → build_runner → flutter test --tags bdd → cucumber.json
                                     → plugin Cucumber Reports + HTML + JUnit</pre>
<p><b>Por qué Cucumber corre sin emulador:</b> <code>bdd_widget_test</code> traduce cada escenario de Gherkin a un <code>testWidgets</code>, así que los escenarios son widget tests que corren con <code>flutter test</code> en la propia máquina. Jenkins corre como <code>LocalSystem</code>, sin escritorio ni dispositivo, y una alternativa basada en <code>flutter_driver</code> no podría arrancar ahí.</p>

<h2>5.1 Ejecución verificada (1 de diciembre de 2026)</h2>
<table>
<thead><tr><th>Build</th><th>Origen</th><th>Commit</th><th>Resultado</th><th>Duración</th><th>Pruebas</th></tr></thead>
<tbody>
<tr><td>Adopet-CI #8</td><td>Lanzado por el usuario</td><td>77bbb66</td><td class="pass">SUCCESS</td><td>3 min 58 s</td><td>124 unitarias y de widget, 0 fallos; APK y web archivados</td></tr>
<tr><td>Adopet-BDD #1</td><td>Disparado por Adopet-CI #8</td><td>77bbb66</td><td class="pass">SUCCESS</td><td>1 min 38 s</td><td>7 features, 34 escenarios, 153 pasos, 0 fallos</td></tr>
<tr><td>Adopet-CI #9</td><td>Cambio en SCM (sondeo cada 15 min)</td><td>77bbb66</td><td class="pass">SUCCESS</td><td>2 min 52 s</td><td>124 unitarias, 0 fallos</td></tr>
<tr><td>Adopet-BDD #2</td><td>Disparado por Adopet-CI #9</td><td>77bbb66</td><td class="pass">SUCCESS</td><td>26 s</td><td>34 escenarios, 0 fallos</td></tr>
</tbody>
</table>

<figure><img src="shots/jenkins-dashboard.jpg"><figcaption>Figura 5. Panel de Jenkins: Adopet-CI (#9) y Adopet-BDD (#2) con su último build en verde.</figcaption></figure>
<figure><img src="shots/jenkins-ci-build.jpg"><figcaption>Figura 6. Adopet-CI #8: commit 77bbb66 desde GitHub, artefactos archivados (APK, web, JUnit, cobertura) y pruebas sin fallos.</figcaption></figure>
<figure><img src="shots/jenkins-ci-stages.jpg"><figcaption>Figura 7. Etapas de Adopet-CI #8 en verde; en <i>Post Actions</i> se ve el disparo del job Adopet-BDD.</figcaption></figure>
<figure><img src="shots/jenkins-ci-tests.jpg"><figcaption>Figura 8. Resultados JUnit de Adopet-CI #8: 124 pruebas unitarias y de widget, todas en verde.</figcaption></figure>

<h2>5.2 Proyecto Cucumber corriendo en Jenkins</h2>
<figure><img src="shots/jenkins-bdd-build.jpg"><figcaption>Figura 9. Adopet-BDD #1, iniciado por el proyecto upstream Adopet-CI #8. Enlaces <i>Cucumber reports</i> y <i>Reporte BDD (Cucumber)</i> en el menú.</figcaption></figure>
<figure><img src="shots/jenkins-bdd-stages.jpg"><figcaption>Figura 10. Etapas del pipeline de Cucumber: Generar escenarios, Ejecutar escenarios y Reportes; en <i>Post Actions</i>, <i>Cucumber reports</i> y <i>Publish HTML reports</i>.</figcaption></figure>
<figure><img src="shots/jenkins-cucumber-overview.jpg"><figcaption>Figura 11. Plugin <i>Cucumber Reports</i>: las 7 features con 153 pasos y 34 escenarios en verde.</figcaption></figure>
<figure><img src="shots/jenkins-cucumber-feature.jpg"><figcaption>Figura 12. Detalle de la feature «Registro de donaciones» con los pasos Dado / Entonces / Y de un escenario.</figcaption></figure>
<figure><img src="shots/jenkins-bdd-html.jpg"><figcaption>Figura 13. Reporte HTML propio (<code>tool/cucumber_html.dart</code>) publicado con <i>HTML Publisher</i> en el mismo build.</figcaption></figure>

<h2>5.3 Ejecución local con salida estilo Cucumber</h2>
<p>El script <code>tool/bdd.ps1</code> hace lo mismo que el pipeline (genera, ejecuta y convierte a Cucumber JSON) e imprime cada escenario con sus pasos, al estilo del formateador <i>pretty</i> de Cucumber.</p>
<figure class="tall"><img src="shots/terminal-bdd.png"><figcaption>Figura 14. Salida real de <code>.\\tool\\bdd.ps1</code>: 7 features, 34 escenarios en verde, 153 pasos.</figcaption></figure>
"""

# ---------------------------------------------------------------- Resultados
resultados = f"""
<h2>7.1 Resumen de resultados</h2>
<table>
<thead><tr><th style="width:34%">Indicador</th><th>Resultado</th><th style="width:22%">Criterio del plan</th></tr></thead>
<tbody>
<tr><td>Análisis estático (<code>flutter analyze</code>)</td><td class="pass">0 avisos</td><td>Sin errores ✔</td></tr>
<tr><td>Pruebas unitarias y de widget</td><td class="pass">124 / 124 en verde (Adopet-CI #8)</td><td>100 % ✔</td></tr>
<tr><td>Escenarios BDD (Cucumber)</td><td class="pass">34 / 34 escenarios, 153 / 153 pasos (Adopet-BDD #1)</td><td>100 % ✔</td></tr>
<tr><td>Compilación Android y web</td><td class="pass">app-debug.apk y adopet-web.zip archivados</td><td>Artefactos generados ✔</td></tr>
<tr><td>Casos de prueba del plan (30)</td><td>{auto} automatizados (en verde) · {parc} parciales · {tot-auto-parc} manuales</td><td>≥ 95 % aprobados</td></tr>
<tr><td>Ejecución manual en TestRail</td><td class="warn">Pendiente: casos listos para importar; ronda manual según cronograma (hasta el 9/12)</td><td>—</td></tr>
</tbody>
</table>

<h2>7.2 Conclusiones</h2>
<ul>
<li><b>Los oráculos dirigieron el diseño de las pruebas.</b> Al aplicar HTSM, cada requisito quedó atado a una fuente de verdad concreta (claims del plan, expectativas del usuario, estándares WCAG, consistencia interna). En las pruebas automatizadas el oráculo es literal: cada paso <i>Entonces</i> termina en un <code>expect</code>.</li>
<li><b>Gherkin en español acercó los requisitos al código.</b> Los 34 escenarios son legibles para alguien que no programa y, a la vez, se ejecutan en cada build. Las tablas de decisión (permisos por rol) y los valores límite (tramos de edad) se expresaron con <i>Esquema del escenario</i> y <i>Ejemplos</i>.</li>
<li><b>Separar el BDD del CI fue una decisión de diseño útil.</b> Un escenario en rojo deja Adopet-BDD en amarillo con el reporte Cucumber publicado, pero no impide compilar el APK y la web. Además los escenarios se pueden lanzar solos en menos de dos minutos.</li>
<li><b>Correr Cucumber sin emulador fue lo que hizo posible el CI.</b> Con <code>bdd_widget_test</code> los escenarios son widget tests; el Jenkins de la máquina no tiene dispositivo ni escritorio.</li>
<li><b>Lo que falta.</b> Lo que depende de Supabase real (RLS, Realtime, RPC, Storage) solo tiene cobertura manual. El siguiente paso es ejecutar la ronda manual en TestRail y añadir pruebas de integración contra un proyecto Supabase de pruebas, para que una regresión de seguridad no pueda pasar el CI.</li>
</ul>
"""

out = src.replace('<!--TESTRAIL-->', testrail).replace('<!--JENKINS-->', jenkins).replace('<!--RESULTADOS-->', resultados)
open(os.path.join(D, 'informe_final.html'), 'w', encoding='utf-8').write(out)
print('ok', tot, auto, parc)
