#!/usr/bin/env python3
"""Crea (o reutiliza) la cuenta demo de Slay y le siembra datos ficticios por la
API REST de Supabase, con el JWT del propio usuario demo (RLS aplica).

Uso: python3 tools/sembrar_demo.py .env ~/.config/slay-demo/credenciales
El archivo de credenciales (fuera del repo) guarda EMAIL y PASSWORD.
"""
import json, os, secrets, sys, uuid, urllib.request, urllib.error
from datetime import datetime, timedelta, timezone

env = {}
for line in open(sys.argv[1]):
    line = line.strip()
    if line and not line.startswith('#') and '=' in line:
        k, v = line.split('=', 1)
        env[k] = v.strip().strip('"').strip("'")
URL, KEY = env['SUPABASE_URL'], env['SUPABASE_ANON_KEY']
CRED = sys.argv[2]

if os.path.exists(CRED):
    cred = dict(l.strip().split('=', 1) for l in open(CRED) if '=' in l)
else:
    cred = {'EMAIL': 'demo@example.com', 'PASSWORD': secrets.token_urlsafe(18)}
    os.makedirs(os.path.dirname(CRED), exist_ok=True)
    with open(CRED, 'w') as f:
        f.write(f"EMAIL={cred['EMAIL']}\nPASSWORD={cred['PASSWORD']}\n")
    os.chmod(CRED, 0o600)


def call(method, path, body=None, token=None, prefer=None):
    req = urllib.request.Request(URL + path, method=method,
                                 data=json.dumps(body).encode() if body is not None else None)
    req.add_header('apikey', KEY)
    req.add_header('Content-Type', 'application/json')
    req.add_header('Authorization', f'Bearer {token or KEY}')
    if prefer:
        req.add_header('Prefer', prefer)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            txt = r.read().decode()
            return json.loads(txt) if txt else None
    except urllib.error.HTTPError as e:
        raise SystemExit(f'{method} {path} → {e.code}: {e.read().decode()[:300]}')


def login():
    try:
        return call('POST', '/auth/v1/token?grant_type=password',
                    {'email': cred['EMAIL'], 'password': cred['PASSWORD']})
    except SystemExit:
        return None


s = login()
if not s:
    r = call('POST', '/auth/v1/signup', {'email': cred['EMAIL'], 'password': cred['PASSWORD']})
    if not r.get('access_token'):
        raise SystemExit('Registro sin sesión: ¿sigue activo "Confirm email" en Supabase?')
    s = r
tok, uid = s['access_token'], s['user']['id']
print('demo uid', uid)

# ── Verificación RLS: el demo solo ve filas propias ─────────────────────────
for t in ['categories', 'tasks', 'finance_accounts', 'finance_transactions']:
    rows = call('GET', f'/rest/v1/{t}?select=user_id', token=tok)
    ajenas = [r for r in rows if r['user_id'] != uid]
    print(f'RLS {t}: {len(rows)} visibles, {len(ajenas)} ajenas')
    assert not ajenas, f'RLS FALLA en {t}'

# ── Limpieza (solo datos del demo) ──────────────────────────────────────────
for t in ['finance_transactions', 'tasks', 'categories', 'finance_categories', 'finance_accounts']:
    call('DELETE', f'/rest/v1/{t}?user_id=eq.{uid}', token=tok)

TZ = timezone(timedelta(hours=-5))  # Colombia
hoy = datetime.now(TZ).replace(hour=0, minute=0, second=0, microsecond=0)
def d(dias, h=0, m=0):
    # Tareas: hora de pared SIN zona, como la escribe la app.
    return (hoy + timedelta(days=dias, hours=h, minutes=m)).strftime("%Y-%m-%dT%H:%M:%S")

# ── Tareas ──────────────────────────────────────────────────────────────────
cats = [('Universidad', '#C2410C'), ('Trabajo', '#2196F3'), ('Casa', '#2F7A3B'),
        ('Salud', '#B91C3C'), ('Proyectos', '#9C27B0'), ('Compras', '#8A5A00')]
cat_ids = {}
for i, (n, c) in enumerate(cats):
    cid = str(uuid.uuid4()); cat_ids[n] = cid
    call('POST', '/rest/v1/categories', {'id': cid, 'name': n, 'color': c, 'sort_order': i}, tok)

P, C = 'Pendiente', 'Completado'
tareas = [
    # (categoría, título, estado, date, reminder)
    ('Trabajo', 'Revisar el informe trimestral', P, d(0), d(0, 10)),
    ('Universidad', 'Estudiar para el parcial de Cálculo', P, d(0), None),
    ('Casa', 'Pagar el recibo de la luz', P, d(0), d(0, 18)),
    ('Trabajo', 'Responder correos pendientes', P, d(0), None),
    ('Compras', 'Comprar frutas y verduras', P, d(0), d(0, 17, 30)),
    ('Salud', 'Salir a correr 30 minutos', C, d(0), None),
    ('Universidad', 'Entregar el taller de Física', P, d(2), d(2, 8)),
    ('Universidad', 'Leer el capítulo 4 de Bases de Datos', P, d(3), None),
    ('Universidad', 'Preparar la exposición de Ética', P, d(6), d(6, 14)),
    ('Universidad', 'Repasar apuntes de Álgebra', C, d(-1), None),
    ('Trabajo', 'Reunión de planeación del sprint', P, d(1), d(1, 9)),
    ('Trabajo', 'Actualizar el tablero de tareas', P, d(4), None),
    ('Casa', 'Lavar la ropa', P, d(1), None),
    ('Casa', 'Organizar el escritorio', C, d(-2), None),
    ('Salud', 'Cita con el odontólogo', P, d(5), d(5, 15)),
    ('Salud', 'Tomar 2 litros de agua', P, d(1), None),
    ('Proyectos', 'Diseñar el logo del portafolio', P, d(3), None),
    ('Proyectos', 'Publicar la versión 1.0 de la app', P, d(8), d(8, 20)),
    ('Compras', 'Cuadernos y lapiceros', P, d(9), None),
    ('Compras', 'Regalo de cumpleaños para Ana', P, d(12), d(12, 11)),
]
orden = {}
task_ids = {}
for cat, t, st, dt, rem in tareas:
    tid = str(uuid.uuid4()); task_ids[t] = tid
    orden[cat] = orden.get(cat, 0) + 1
    call('POST', '/rest/v1/tasks', {'id': tid, 'category_id': cat_ids[cat], 'title': t, 'status': st,
                                     'date': dt, 'reminder': rem, 'sort_order': orden[cat]}, tok)

for i, (t, st) in enumerate([('Derivadas implícitas', C), ('Integrales por partes', P),
                             ('Resolver el taller 3', P), ('Repasar con el grupo de estudio', P)]):
    call('POST', '/rest/v1/subtasks', {'task_id': task_ids['Estudiar para el parcial de Cálculo'],
                                        'title': t, 'status': st, 'sort_order': i}, tok)

# ── Finanzas (mismos ids fijos que las semillas de la app) ──────────────────
A = lambda n: f'c3000000-0000-4000-8000-00000000000{n}'
I = lambda n: f'a1000000-0000-4000-8000-0000000000{n:02d}'
G = lambda n: f'b2000000-0000-4000-8000-0000000000{n:02d}'
pal = ['#FA5252', '#FB923C', '#FACC15', '#EAB308', '#84CC16', '#14B8A6', '#A855F7', '#06B6D4']
for i, (n, ty, b) in enumerate([('Efectivo', 'cash', 350000), ('Banco', 'account', 1450000), ('Tarjeta', 'card', 0)]):
    call('POST', '/rest/v1/finance_accounts', {'id': A(i + 1), 'name': n, 'type': ty, 'initial_balance': b,
                                               'current_balance': b, 'sort_order': i}, tok)
ingresos = ['Salario 💼', 'Ventas 🛒', 'Freelance 💻', 'Regalos 🎁', 'Reembolsos ↩️', 'Otros ingresos 💵']
gastos = ['Comida 🍔', 'Transporte 🚌', 'Hogar 🏠', 'Servicios 💡', 'Salud 💊', 'Educación 📚', 'Ropa 👕',
          'Entretenimiento 🎮', 'Cuidado personal 💈', 'Mascotas 🐾', 'Regalos 🎁', 'Otros gastos 📦']
for lista, fn, ty in [(ingresos, I, 'income'), (gastos, G, 'expense')]:
    for i, n in enumerate(lista):
        call('POST', '/rest/v1/finance_categories', {'id': fn(i + 1), 'name': n, 'type': ty, 'icon': n.split(' ')[-1],
                                                     'color': pal[i % len(pal)], 'sort_order': i}, tok)

mes = hoy.replace(day=1)
def fecha(dia, meses_atras=0, h=12):
    base = mes
    for _ in range(meses_atras):
        base = (base - timedelta(days=1)).replace(day=1)
    return (base + timedelta(days=dia - 1, hours=h)).isoformat()

tx = []
def t(tipo, monto, cuenta, cat, f, nota, hacia=None, fee=0):
    # id determinista: volver a sembrar actualiza las mismas filas (sin duplicados locales).
    tx.append({'id': str(uuid.uuid5(uuid.NAMESPACE_URL, f'slay-demo/{f}/{nota}/{monto}')), 'type': tipo, 'amount': monto, 'fee': fee, 'account_id': A(cuenta),
               'to_account_id': A(hacia) if hacia else None, 'category_id': cat, 'date': f, 'note': nota})

# Meses anteriores (para estadísticas totales de 6 meses)
# Meses anteriores: todo sale del banco para que los saldos sean creíbles.
for m, (sal, gas) in enumerate([(2600000, 2350000), (2600000, 2610000), (2600000, 2180000),
                                (2600000, 2420000), (2600000, 1990000)], start=1):
    t('income', sal, 2, I(1), fecha(1, m, 9), 'Nómina')
    t('expense', round(gas * 0.35), 2, G(3), fecha(3, m), 'Arriendo')
    t('expense', round(gas * 0.25), 2, G(1), fecha(10, m), 'Mercado del mes')
    t('expense', round(gas * 0.15), 2, G(4), fecha(12, m), 'Servicios')
    t('expense', round(gas * 0.25), 2, G(8), fecha(20, m), 'Salidas')
# Mes actual (hasta hoy)
dia_hoy = hoy.day
mov = [
    ('income', 3200000, 2, I(1), 1, 'Nómina de noviembre'),
    ('expense', 850000, 2, G(3), 2, 'Arriendo'),
    ('expense', 96500, 2, G(4), 4, 'Recibo de la luz'),
    ('expense', 62000, 2, G(4), 4, 'Internet hogar'),
    ('expense', 184300, 1, G(1), 5, 'Mercado de la semana'),
    ('expense', 12000, 1, G(2), 6, 'Bus a la universidad'),
    ('income', 450000, 2, I(3), 8, 'Diseño de logo'),
    ('expense', 38000, 3, G(8), 9, 'Cine'),
    ('expense', 120000, 2, G(6), 10, 'Curso en línea'),
    ('expense', 45500, 1, G(1), 12, 'Almuerzo con el equipo'),
    ('expense', 89900, 3, G(7), 14, 'Camiseta deportiva'),
    ('expense', 35000, 1, G(5), 15, 'Farmacia'),
    ('income', 120000, 1, I(2), 16, 'Venta de libros usados'),
    ('expense', 15000, 1, G(2), 17, 'Taxi'),
    ('expense', 158700, 1, G(1), 19, 'Mercado de la semana'),
    ('expense', 25000, 1, G(9), 20, 'Peluquería'),
    ('expense', 42000, 3, G(10), 21, 'Comida del perro'),
    ('income', 380000, 2, I(3), 22, 'Página web para cliente'),
    ('expense', 27500, 1, G(1), 23, 'Desayuno'),
    ('expense', 60000, 3, G(11), 24, 'Regalo de cumpleaños'),
    ('expense', 18500, 1, G(1), 25, 'Antojos'),
]
for tipo, monto, cuenta, cat, dia, nota in mov:
    if dia <= dia_hoy:
        t(tipo, monto, cuenta, cat, fecha(dia, 0, 13), nota)
if dia_hoy >= 7:
    t('transfer', 200000, 2, None, fecha(7, 0, 10), 'Retiro en cajero', hacia=1, fee=4500)
for row in tx:
    call('POST', '/rest/v1/finance_transactions', row, tok)

print(f'✔ {len(cats)} categorías, {len(tareas)} tareas, 4 subtareas, 3 cuentas, '
      f'{len(ingresos) + len(gastos)} categorías de finanzas, {len(tx)} movimientos')
print('Cuenta demo:', cred['EMAIL'], '(contraseña en', CRED + ')')
