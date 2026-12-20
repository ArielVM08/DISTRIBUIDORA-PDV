# Distribuidora PDV

Sistema de ponto de venda (PDV) para uma distribuidora de bebidas. Permite consultar o estoque, montar o carrinho, escolher a forma de pagamento e emitir o recibo, com login para operadores e clientes.

> Projeto de estudo desenvolvido por ArielVM. Todos os dados (produtos, clientes e vendas) são fictícios.

<!-- Coloque aqui um print da tela: ![Tela do PDV](docs/tela-pdv.png) -->

## Funcionalidades

- Login de operadores (administradores) e de clientes, com sessão por cookie
- Estoque com busca por nome e filtro por categoria (cerveja, destilado, vinho, refrigerante, energético)
- Carrinho que respeita a quantidade disponível em estoque
- Pagamento em dinheiro, Pix, crédito ou débito
- Registro da venda com baixa automática no estoque e recibo na tela
- Venda no balcão com CPF opcional do cliente (vazio = consumidor final)
- API para listar vendas e cancelar uma venda, com devolução ao estoque (apenas administradores)

## Tecnologias

| Camada | Tecnologia |
|---|---|
| Frontend | HTML, CSS e JavaScript puro |
| Backend | Python + Flask |
| Banco de dados | PostgreSQL no Supabase (acesso direto via `psycopg2`) |
| Hospedagem | Vercel |

## Decisões de segurança

- O preço e o total são calculados **no servidor**, a partir do banco. O navegador só envia o id do produto e a quantidade.
- A venda roda em **uma transação**, com `SELECT ... FOR UPDATE` nos produtos, o que evita vender além do estoque quando duas vendas acontecem ao mesmo tempo.
- Senhas guardadas com **hash bcrypt** (`pgcrypto`).
- Colunas com `CHECK` impedem estoque negativo e quantidade zero ou negativa.
- **RLS** ligado em todas as tabelas, e rotas administrativas protegidas por perfil.
- Segredos (`SECRET_KEY` e `DATABASE_URL`) ficam em variáveis de ambiente, nunca no código.

## Estrutura

```
├── app.py                    # API Flask (login, estoque, vendas)
├── distribuidora-pdv.html    # Interface do PDV
├── public/index.html         # Cópia da interface, servida pela Vercel
├── schema.sql                # Tabelas, dados de exemplo e RLS (Supabase)
├── requirements.txt
└── .env.example              # Modelo das variáveis de ambiente
```

## Como rodar localmente

Requisitos: Python 3.9 ou superior e uma conta gratuita no [Supabase](https://supabase.com).

1. **Clone o repositório e crie o ambiente virtual**
   ```bash
   git clone https://github.com/SEU_USUARIO/distribuidora-pdv.git
   cd distribuidora-pdv
   python -m venv .venv
   .venv\Scripts\activate          # Mac/Linux: source .venv/bin/activate
   pip install -r requirements.txt
   ```
2. **Crie o banco:** no Supabase, abra *SQL Editor*, cole o conteúdo de `schema.sql` e execute.
3. **Configure o ambiente:** copie `.env.example` para `.env` e preencha:
   - `SECRET_KEY`: gere com `python -c "import secrets; print(secrets.token_hex(32))"`
   - `DATABASE_URL`: URI do *Session pooler* do Supabase (botão *Connect*), com a senha do banco
4. **Inicie o servidor**
   ```bash
   python app.py
   ```
5. Acesse **http://localhost:5000**.

Usuários criados pelo `schema.sql` para testes locais: `admin`, `caixa1` e `gerente` (senha `1234`), e `cliente1` a `cliente100` (senha `senha1` a `senha100`). **Troque essas senhas antes de publicar o sistema.**

## Demonstração online

- Endereço: _(preencha com o link da Vercel)_
- Usuário de demonstração: _(preencha)_

Os dados são fictícios e podem ser reiniciados a qualquer momento. O banco roda no plano gratuito do Supabase, que pausa projetos com pouca atividade; se o site não responder, o banco pode estar pausado.

## Próximos passos

- Telas de histórico de vendas e de cancelamento no frontend
- Cadastro e edição de produtos pelo administrador
- Cálculo de troco para pagamento em dinheiro
