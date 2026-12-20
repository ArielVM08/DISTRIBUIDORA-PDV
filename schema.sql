-- Distribuidora PDV — Supabase (Postgres). Rode no SQL Editor > New query > Run.
-- Regras (estoque, total, cancelamento) ficam no app.py, dentro de transações: sem triggers.
create extension if not exists pgcrypto with schema extensions;

create table usuarios_adm (
  id_usuario int generated always as identity primary key,
  nome  varchar(100) not null unique,
  senha varchar(255) not null              -- hash bcrypt
);
insert into usuarios_adm (nome, senha)
select n, extensions.crypt('1234', extensions.gen_salt('bf', 8))
from unnest(array['admin','caixa1','gerente']) n;

create table clientes (
  id_cliente int generated always as identity primary key,
  nome     varchar(100) not null unique,
  senha    varchar(255) not null,          -- hash bcrypt
  cpf      char(11) not null unique,
  telefone varchar(15)
);
insert into clientes (nome, senha, cpf, telefone)
select 'cliente'||n, extensions.crypt('senha'||n, extensions.gen_salt('bf', 8)),
       lpad(n::text, 11, '0'), '(85) 99001-'||lpad(n::text, 4, '0')
from generate_series(1, 100) n;

create table estoque (
  id_produto int generated always as identity primary key,
  nome       varchar(100)  not null,
  preco      numeric(10,2) not null check (preco >= 0),
  quantidade int           not null default 0 check (quantidade >= 0),  -- nunca fica negativo
  categoria  varchar(30)   not null default 'Outros'
);

INSERT INTO estoque (nome, preco, quantidade) VALUES
('Skol Lata 350ml',          3.50,  200),
('Brahma Lata 350ml',        3.50,  200),
('Antarctica Lata 350ml',    3.50,  200),
('Heineken Long Neck',        6.00,  150),
('Budweiser Long Neck',       5.50,  150),
('Corona Long Neck',          7.00,  100),
('Stella Artois',             6.50,  100),
('Amstel Lata',               4.00,  180),
('Itaipava Lata',             3.00,  200),
('Devassa Lata',              3.50,  180),
('Vodka Smirnoff',           25.00,   80),
('Vodka Absolut',            70.00,   40),
('Whisky Red Label',         90.00,   50),
('Whisky Black Label',      150.00,   30),
('Cachaça 51',               12.00,  100),
('Cachaça Velho Barreiro',   15.00,   80),
('Gin Tanqueray',           120.00,   25),
('Rum Bacardi',              60.00,   50),
('Tequila Jose Cuervo',     110.00,   30),
('Licor Amarula',            95.00,   35),
('Vinho Tinto Suave',        20.00,   60),
('Vinho Tinto Seco',         25.00,   60),
('Vinho Branco Suave',       22.00,   60),
('Vinho Branco Seco',        26.00,   55),
('Vinho Rosé',               24.00,   55),
('Vinho Chileno',            35.00,   40),
('Vinho Argentino',          40.00,   40),
('Espumante Brut',           50.00,   30),
('Espumante Moscatel',       45.00,   30),
('Vinho Importado Premium',  80.00,   20),
('Coca-Cola 2L',             10.00,  150),
('Coca-Cola Lata',            4.00,  200),
('Pepsi 2L',                  9.00,  120),
('Guaraná Antarctica 2L',     8.50,  130),
('Fanta Laranja 2L',          9.50,  100),
('Sprite 2L',                 9.50,  100),
('Fanta Uva 2L',              9.50,   80),
('Guaraná Lata',              3.50,  180),
('Pepsi Lata',                3.50,  150),
('Coca-Cola Zero Lata',       4.00,  150),
('Red Bull 250ml',           10.00,  120),
('Monster Energy',           12.00,  100),
('Burn Energy',               8.00,   80),
('Fusion Energy',             7.00,   80),
('TNT Energy',                6.50,   90),
('Red Bull Tropical',        11.00,   80),
('Monster Mango',            13.00,   70),
('Monster Zero',             12.50,   70),
('Red Bull Sugarfree',       10.50,   90),
('Energy Drink Nacional',     5.00,  100),
('Skol Beats',                8.00,  120),
('Ice Smirnoff',              9.00,  100),
('Cerveja Petra',             4.00,  150),
('Cerveja Eisenbahn',         7.00,   80),
('Cerveja Colorado',          8.00,   70),
('Cerveja Baden Baden',      10.00,   60),
('Gin Nacional',             60.00,   40),
('Whisky Passport',          70.00,   45),
('Whisky Old Parr',         130.00,   25),
('Vodka Orloff',             20.00,   90),
('Cachaça Artesanal',        30.00,   60),
('Rum Montilla',             40.00,   50),
('Licor 43',                120.00,   20),
('Tequila Nacional',         60.00,   35),
('Vinho de Mesa',            15.00,   70),
('Vinho Suave Nacional',     18.00,   65),
('Espumante Nacional',       35.00,   30),
('Refrigerante Dolly 2L',     6.00,  100),
('Refrigerante Convenção',    5.50,   90),
('Guaraná Jesus',             7.00,   80),
('Energético Baly',           5.00,  100),
('Energético Flying Horse',   6.00,   80),
('Energético Extra Power',    4.50,  100),
('Cerveja Proibida',          3.50,  150),
('Cerveja Lokal',             3.00,  150),
('Cerveja Crystal',           3.00,  180),
('Cerveja Glacial',           2.80,  180),
('Cerveja Nova Schin',        3.20,  170),
('Vodka Natasha',            18.00,   80),
('Vodka Askov',              17.00,   90),
('Whisky Natu Nobilis',      35.00,   50),
('Whisky Drury''s',          40.00,   45),
('Gin Bombay',              140.00,   20),
('Gin Beefeater',           110.00,   25),
('Rum Havana Club',         120.00,   25),
('Licor Baileys',           100.00,   30),
('Tequila Gold',            130.00,   20),
('Vinho Francês',            90.00,   25),
('Vinho Italiano',           85.00,   25),
('Espumante Rosé',           55.00,   25),
('Coca-Cola 600ml',           6.00,  150),
('Pepsi 600ml',               5.50,  130),
('Guaraná 600ml',             5.00,  130),
('Fanta 600ml',               5.50,  120),
('Sprite Lata',               3.50,  150),
('Red Bull 473ml',           18.00,   80),
('Monster 473ml',            15.00,   80);

update estoque set categoria='Cerveja'      where categoria='Outros' and nome ~* 'skol|brahma|antarctica|heineken|budweiser|corona|stella|amstel|itaipava|devassa|petra|crystal|schin|glacial|eisenbahn|colorado|baden|cerveja';
update estoque set categoria='Destilado'    where categoria='Outros' and nome ~* 'vodka|whisky|cachaça|gin|rum|tequila|licor';
update estoque set categoria='Vinho'        where categoria='Outros' and nome ~* 'vinho|espumante';
update estoque set categoria='Refrigerante' where categoria='Outros' and nome ~* 'coca.cola|pepsi|guaraná|fanta|sprite|refrigerante';
update estoque set categoria='Energético'   where categoria='Outros' and nome ~* 'red bull|monster|burn|tnt|baly|energy|energético';

create table vendas (
  id_venda   int generated always as identity primary key,
  id_cliente int references clientes(id_cliente),       -- null = consumidor final
  id_usuario int references usuarios_adm(id_usuario),   -- null = cliente comprou sozinho
  data_venda timestamptz not null default now(),
  forma_pagamento varchar(20) not null check (forma_pagamento in ('dinheiro','pix','credito','debito')),
  total  numeric(10,2) not null default 0 check (total >= 0),
  status varchar(20)   not null default 'concluida' check (status in ('concluida','cancelada','pendente'))
);
create table itens_venda (
  id_item    int generated always as identity primary key,
  id_venda   int not null references vendas(id_venda),
  id_produto int not null references estoque(id_produto),
  quantidade int not null check (quantidade > 0),
  preco_unit numeric(10,2) not null,                     -- preço no momento da venda
  subtotal   numeric(10,2) generated always as (quantidade * preco_unit) stored
);
create index on itens_venda (id_venda);
create index on vendas (data_venda desc);

create view vw_vendas_resumo with (security_invoker = true) as
select v.id_venda, coalesce(c.nome,'Consumidor final') as cliente, coalesce(u.nome,'Autoatendimento') as operador,
       v.data_venda, v.forma_pagamento, v.status, v.total
from vendas v left join clientes c on c.id_cliente = v.id_cliente
              left join usuarios_adm u on u.id_usuario = v.id_usuario;
create view vw_estoque_baixo with (security_invoker = true) as
select id_produto, nome, preco, quantidade from estoque where quantidade < 30 order by quantidade;

-- SEGURANÇA: o Supabase expõe as tabelas por uma API pública (chave anon). Com RLS ligado e sem policies,
-- ninguém acessa por ela; o Flask conecta direto como "postgres" e não é afetado.
alter table usuarios_adm enable row level security;
alter table clientes     enable row level security;
alter table estoque      enable row level security;
alter table vendas       enable row level security;
alter table itens_venda  enable row level security;
