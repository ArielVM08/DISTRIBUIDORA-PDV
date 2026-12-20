"""Distribuidora PDV — Flask + Supabase (Postgres)
1) pip install -r requirements.txt
2) Supabase > SQL Editor: rode o schema.sql (com o INSERT de produtos colado)
3) Copie .env.example para .env e preencha SECRET_KEY e DATABASE_URL
4) python app.py  ->  abra http://localhost:5000  (não abra o .html direto)
"""
import os
from decimal import Decimal
from functools import wraps
from zoneinfo import ZoneInfo

import psycopg2
import psycopg2.extras
from dotenv import load_dotenv
from flask import Flask, request, jsonify, session, send_from_directory

load_dotenv()
app = Flask(__name__)
app.secret_key = os.environ['SECRET_KEY']
app.config.update(SESSION_COOKIE_HTTPONLY=True, SESSION_COOKIE_SAMESITE='Lax',
                  SESSION_COOKIE_SECURE=os.getenv('FLASK_ENV') == 'production')
TZ = ZoneInfo('America/Fortaleza')


def get_db():
    return psycopg2.connect(os.environ['DATABASE_URL'], cursor_factory=psycopg2.extras.RealDictCursor)


def login_required(f):
    @wraps(f)
    def wrapper(*a, **k):
        if 'user_id' not in session:
            return jsonify({'error': 'Sessão expirada. Faça login novamente.'}), 401
        return f(*a, **k)
    return wrapper


def adm_required(f):
    @wraps(f)
    @login_required
    def wrapper(*a, **k):
        if session.get('user_role') != 'adm':
            return jsonify({'error': 'Acesso negado'}), 403
        return f(*a, **k)
    return wrapper


@app.route('/')
def index():
    return send_from_directory('.', 'distribuidora-pdv.html')


@app.post('/api/login')
def login():
    d = request.get_json(silent=True) or {}
    nome, senha = str(d.get('nome', '')).strip(), str(d.get('senha', '')).strip()
    if not nome or not senha:
        return jsonify({'error': 'Preencha nome e senha'}), 400
    conn = get_db()
    try:
        with conn, conn.cursor() as cur:
            cur.execute("SELECT id_usuario AS id, nome, 'adm' AS role FROM usuarios_adm "
                        "WHERE nome=%s AND senha = extensions.crypt(%s, senha)", (nome, senha))
            user = cur.fetchone()
            if not user:
                cur.execute("SELECT id_cliente AS id, nome, 'cli' AS role FROM clientes "
                            "WHERE nome=%s AND senha = extensions.crypt(%s, senha)", (nome, senha))
                user = cur.fetchone()
    finally:
        conn.close()
    if not user:
        return jsonify({'error': 'Usuário ou senha inválidos'}), 401
    session.clear()
    session.update(user_id=user['id'], user_role=user['role'], user_nome=user['nome'])
    return jsonify(dict(user))


@app.post('/api/logout')
def logout():
    session.clear()
    return jsonify({'ok': True})


@app.get('/api/me')
def me():
    if 'user_id' not in session:
        return jsonify({'logado': False})
    return jsonify({'logado': True, 'id': session['user_id'],
                    'nome': session['user_nome'], 'role': session['user_role']})


@app.get('/api/estoque')
@login_required
def get_estoque():
    conn = get_db()
    try:
        with conn, conn.cursor() as cur:
            cur.execute("SELECT id_produto, nome, preco, quantidade, categoria FROM estoque ORDER BY nome")
            return jsonify(cur.fetchall())
    finally:
        conn.close()


@app.post('/api/venda')
@login_required
def criar_venda():
    d = request.get_json(silent=True) or {}
    pgto = d.get('forma_pagamento')
    if pgto not in ('dinheiro', 'pix', 'credito', 'debito'):
        return jsonify({'error': 'Forma de pagamento inválida'}), 400
    qtds = {}  # preço e total enviados pelo navegador são ignorados
    try:
        for it in d.get('itens') or []:
            pid, q = int(it['id_produto']), int(it['quantidade'])
            if q <= 0:
                raise ValueError
            qtds[pid] = qtds.get(pid, 0) + q
    except (KeyError, TypeError, ValueError):
        return jsonify({'error': 'Itens inválidos'}), 400
    if not qtds:
        return jsonify({'error': 'Carrinho vazio'}), 400

    role, uid = session['user_role'], session['user_id']
    id_cliente, id_usuario = (uid, None) if role == 'cli' else (None, uid)
    cpf = ''.join(c for c in str(d.get('cpf_cliente') or '') if c.isdigit())

    conn = get_db()
    try:
        with conn, conn.cursor() as cur:  # commit no fim; rollback se der erro
            if role == 'adm' and cpf:
                cur.execute("SELECT id_cliente FROM clientes WHERE cpf=%s", (cpf,))
                c = cur.fetchone()
                if not c:
                    return jsonify({'error': 'CPF não cadastrado'}), 400
                id_cliente = c['id_cliente']
            total, linhas = Decimal('0'), []
            for pid in sorted(qtds):  # ordem fixa evita deadlock
                cur.execute("SELECT preco, quantidade FROM estoque WHERE id_produto=%s FOR UPDATE", (pid,))
                p = cur.fetchone()
                if not p or p['quantidade'] < qtds[pid]:
                    return jsonify({'error': f'Estoque insuficiente para o produto {pid}'}), 400
                total += p['preco'] * qtds[pid]
                linhas.append((pid, qtds[pid], p['preco']))
            cur.execute("INSERT INTO vendas (id_cliente, id_usuario, forma_pagamento, total) "
                        "VALUES (%s,%s,%s,%s) RETURNING id_venda", (id_cliente, id_usuario, pgto, total))
            id_venda = cur.fetchone()['id_venda']
            for pid, q, preco in linhas:
                cur.execute("INSERT INTO itens_venda (id_venda, id_produto, quantidade, preco_unit) "
                            "VALUES (%s,%s,%s,%s)", (id_venda, pid, q, preco))
                cur.execute("UPDATE estoque SET quantidade = quantidade - %s WHERE id_produto=%s", (q, pid))
        return jsonify({'ok': True, 'id_venda': id_venda, 'total': str(total)})
    except psycopg2.Error:
        app.logger.exception('Erro ao registrar venda')
        return jsonify({'error': 'Erro ao registrar a venda'}), 500
    finally:
        conn.close()


@app.get('/api/vendas')
@adm_required
def listar_vendas():
    conn = get_db()
    try:
        with conn, conn.cursor() as cur:
            cur.execute("SELECT * FROM vw_vendas_resumo ORDER BY data_venda DESC LIMIT 50")
            vendas = cur.fetchall()
    finally:
        conn.close()
    for v in vendas:
        v['data_venda'] = v['data_venda'].astimezone(TZ).strftime('%d/%m/%Y %H:%M')
    return jsonify(vendas)


@app.post('/api/vendas/<int:id_venda>/cancelar')
@adm_required
def cancelar_venda(id_venda):
    conn = get_db()
    try:
        with conn, conn.cursor() as cur:
            cur.execute("SELECT status FROM vendas WHERE id_venda=%s FOR UPDATE", (id_venda,))
            v = cur.fetchone()
            if not v:
                return jsonify({'error': 'Venda não encontrada'}), 404
            if v['status'] == 'cancelada':
                return jsonify({'error': 'Venda já cancelada'}), 400
            cur.execute("UPDATE vendas SET status='cancelada' WHERE id_venda=%s", (id_venda,))
            cur.execute("UPDATE estoque e SET quantidade = e.quantidade + s.q FROM "
                        "(SELECT id_produto, SUM(quantidade) q FROM itens_venda WHERE id_venda=%s GROUP BY id_produto) s "
                        "WHERE e.id_produto = s.id_produto", (id_venda,))
        return jsonify({'ok': True})
    except psycopg2.Error:
        app.logger.exception('Erro ao cancelar venda')
        return jsonify({'error': 'Erro ao cancelar a venda'}), 500
    finally:
        conn.close()


if __name__ == '__main__':
    app.run(debug=os.getenv('FLASK_DEBUG') == '1', port=5000)
