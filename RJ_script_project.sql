--drop la sequence 
DROP SEQUENCE rj_seq_sessions;
DROP SEQUENCE rj_seq_library;
DROP SEQUENCE rj_seq_books;
DROP SEQUENCE rj_seq_authors;
DROP SEQUENCE rj_seq_users;

-- stergere view
DROP VIEW rj_v_library_details;

--stergere sinonim
DROP SYNONYM rj_lib;

--stergere index
DROP INDEX rj_books_title_ix;

-- confirmare INEXISTENTA obiecte (dupa drop)
SELECT object_name, object_type
FROM user_objects
WHERE object_name IN ('RJ_V_LIBRARY_DETAILS','RJ_LIB','RJ_BOOKS_TITLE_IX', 'RJ_SEQ_USERS','RJ_SEQ_AUTHORS','RJ_SEQ_BOOKS','RJ_SEQ_LIBRARY','RJ_SEQ_SESSIONS');

-- drop la tabele daca acestea exista
DROP TABLE rj_reading_sessions CASCADE CONSTRAINTS;
DROP TABLE rj_library CASCADE CONSTRAINTS;
DROP TABLE rj_books CASCADE CONSTRAINTS;
DROP TABLE rj_authors CASCADE CONSTRAINTS;
DROP TABLE rj_users CASCADE CONSTRAINTS;

-- creare tabelul USERS
CREATE TABLE RJ_USERS (
  user_id     NUMBER,
  username    VARCHAR2(50)  NOT NULL,
  mail        VARCHAR2(120) NOT NULL,
  created_at  DATE DEFAULT SYSDATE NOT NULL,

  CONSTRAINT rj_users_pk PRIMARY KEY (user_id),
  CONSTRAINT rj_users_username_uk UNIQUE (username),
  CONSTRAINT rj_users_email_uk UNIQUE (mail)
);

-- creare tabelul AUTHORS
CREATE TABLE RJ_AUTHORS (
  author_id    NUMBER,
  author_name  VARCHAR2(120) NOT NULL,

  CONSTRAINT rj_authors_pk PRIMARY KEY (author_id)
);

-- creare tabelul BOOKS 
CREATE TABLE RJ_BOOKS (
  book_id         NUMBER,
  author_id       NUMBER NOT NULL,
  title           VARCHAR2(200) NOT NULL,
  isbn            VARCHAR2(30),
  pages_total     NUMBER(5) NOT NULL,
  published_year  NUMBER(4),
  
  CONSTRAINT rj_books_pk PRIMARY KEY (book_id),
  CONSTRAINT rj_books_isbn_uk UNIQUE (isbn),
  CONSTRAINT rj_books_pages_ck CHECK (pages_total > 0),
  CONSTRAINT rj_books_year_ck CHECK (published_year IS NULL OR (published_year BETWEEN 1400 AND 2100)),
  CONSTRAINT rj_books_author_fk FOREIGN KEY (author_id) REFERENCES RJ_AUTHORS(author_id)
);

-- creare tabelul LIBRARY (relatia user-book + atribute specifice)
CREATE TABLE RJ_LIBRARY (
  entry_id      NUMBER,
  user_id       NUMBER NOT NULL,
  book_id       NUMBER NOT NULL,
  status        VARCHAR2(12) DEFAULT 'TO_READ' NOT NULL,
  date_added    DATE DEFAULT SYSDATE NOT NULL,
  date_start    DATE,
  date_finish   DATE,
  current_page  NUMBER(5) DEFAULT 0 NOT NULL,
  notes VARCHAR2(50),

  CONSTRAINT rj_library_pk PRIMARY KEY (entry_id),
  CONSTRAINT rj_library_user_fk FOREIGN KEY (user_id) REFERENCES RJ_USERS(user_id),
  CONSTRAINT rj_library_book_fk FOREIGN KEY (book_id) REFERENCES RJ_BOOKS(book_id),
  CONSTRAINT rj_library_user_book_uk UNIQUE (user_id, book_id),
  CONSTRAINT rj_library_status_ck CHECK (status IN ('TO_READ','READING','FINISHED','DROPPED')),
  CONSTRAINT rj_library_page_ck CHECK (current_page >= 0),
  CONSTRAINT rj_library_finished_date_ck CHECK ( status != 'FINISHED' OR date_finish IS NOT NULL),
  CONSTRAINT rj_library_dates_ck CHECK (date_start IS NULL OR date_finish IS NULL OR date_start <= date_finish)
);

-- creare tabelul SESSIONS_TMP - viitor READING_SESSIONS - (log de citit)
CREATE TABLE RJ_SESSIONS_TMP (
  session_id    NUMBER,
  entry_id      NUMBER NOT NULL,
  start_ts      TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  end_ts        TIMESTAMP,
  pages_read    NUMBER(5) NOT NULL,
  minutes_read  NUMBER(6) NOT NULL,

  CONSTRAINT rj_sessions_pk PRIMARY KEY (session_id),
  CONSTRAINT rj_sessions_entry_fk FOREIGN KEY (entry_id) REFERENCES RJ_LIBRARY(entry_id),
  CONSTRAINT rj_sessions_pages_ck CHECK (pages_read > 0),
  CONSTRAINT rj_sessions_minutes_ck CHECK (minutes_read > 0),
  CONSTRAINT rj_sessions_time_ck CHECK (end_ts IS NULL OR start_ts <= end_ts)
);

-- creare SEQUENCE pentru user
CREATE SEQUENCE rj_seq_users
START WITH 1
INCREMENT BY 1
NOCACHE;

-- creare SEQUENCE pentru authors
CREATE SEQUENCE rj_seq_authors
START WITH 1
INCREMENT BY 1
NOCACHE;

-- creare SEQUENCE pentu books
CREATE SEQUENCE rj_seq_books
START WITH 1
INCREMENT BY 1
NOCACHE;

--creare SEQUENCE pentu library
CREATE SEQUENCE rj_seq_library
START WITH 1
INCREMENT BY 1
NOCACHE;

-- creare SEQUENCE pentru reading sessions
CREATE SEQUENCE rj_seq_sessions
START WITH 1
INCREMENT BY 1
NOCACHE;

--verificare existenta SEQUENCE
SELECT sequence_name, min_value, max_value, increment_by, last_number
FROM user_sequences
WHERE sequence_name LIKE 'RJ_SEQ_%'
ORDER BY sequence_name;

-- redenumire coloana la tabelul users
ALTER TABLE RJ_USERS RENAME COLUMN mail TO email;

--redenumire tabel SESSIONS_TMP in READING_SESSIONS
ALTER TABLE RJ_SESSIONS_TMP RENAME TO RJ_READING_SESSIONS;

-- adaugare o coloana (structura) la BOOKS
ALTER TABLE RJ_BOOKS ADD (language_code VARCHAR2(10) DEFAULT 'RO' NOT NULL);

-- modificare dimensiune titlu (structura) BOOKS
ALTER TABLE RJ_BOOKS MODIFY (title VARCHAR2(250));

-- stergere coloana din LIBRARY
ALTER TABLE RJ_LIBRARY DROP COLUMN notes;

-- VERIFICARE TABELE: Confirmarea existenta tabelelor 
SELECT table_name
FROM user_tables
WHERE table_name IN ('RJ_USERS','RJ_AUTHORS','RJ_BOOKS','RJ_LIBRARY','RJ_READING_SESSIONS')
ORDER BY table_name;

-- VERIFICARE TABELE: Structura tabelelor (coloane, tip, nullability, default)
SELECT table_name, column_id, column_name, data_type,
       CASE
         WHEN data_type IN ('CHAR','NCHAR','VARCHAR2','NVARCHAR2') THEN '(' || data_length || ')'
         WHEN data_type = 'NUMBER' AND data_precision IS NOT NULL THEN '(' || data_precision || NVL2(data_scale, ',' || data_scale, '') || ')'
         ELSE NULL
       END AS type_details,
       nullable, data_default
FROM user_tab_columns
WHERE table_name IN ('RJ_USERS','RJ_AUTHORS','RJ_BOOKS','RJ_LIBRARY','RJ_READING_SESSIONS')
ORDER BY table_name, column_id;

-- VERIFICARE TABELE: Lista constrangerilor (PK / FK / UK / CHECK)
SELECT table_name, constraint_name, constraint_type, status, deferrable, deferred, validated, search_condition FROM user_constraints
WHERE table_name IN ('RJ_USERS','RJ_AUTHORS','RJ_BOOKS','RJ_LIBRARY','RJ_READING_SESSIONS')
ORDER BY table_name, constraint_type, constraint_name;

-- VERIFICARE TABELE: Coloanele implicate in fiecare constrangere
SELECT cc.table_name, cc.constraint_name, cc.position, cc.column_name FROM user_cons_columns cc
WHERE cc.table_name IN ('RJ_USERS','RJ_AUTHORS','RJ_BOOKS','RJ_LIBRARY','RJ_READING_SESSIONS')
ORDER BY cc.table_name, cc.constraint_name, cc.position;

--  populare cu date USER 
INSERT INTO RJ_USERS (user_id, username, email, created_at) VALUES (rj_seq_users.NEXTVAL, 'alexandra', 'alexandra@example.com', SYSDATE);
INSERT INTO RJ_USERS (user_id, username, email, created_at) VALUES (rj_seq_users.NEXTVAL, 'maria', 'maria@test.com', SYSDATE);
INSERT INTO RJ_USERS (user_id, username, email, created_at) VALUES (rj_seq_users.NEXTVAL, 'MeNotKnow', 'mnk@gmail.com', SYSDATE);
COMMIT;

--  populare cu date AUTHORS 
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Alexandra Bracken');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Antonie de Saint-Exupery');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Astrid Lindgen');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Brain Tracy');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Chris Colfer');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Chris Columbus');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Christina Diaz Gonzalez');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Dan Brown');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Eddy de Wind');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Ellie Midwood');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Fabio Geda');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Florin Irimia');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Gayle Forman');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Greer Hendricks');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Guillermo C. Infante');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'H. D. Carlton');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Holly Black');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Jasper DeWitt');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Ji-li Jang');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Joel C. Rosenberg');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'John Boyne');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Jorn Lier Horst');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Kass Morgan');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Kate Quinn');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Katherine Arden');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Lucy Strange');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Madeleine LEngle');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Markus Zusak');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Michael Byrne');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Michael Ende');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Monica Sabolo');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Moony Witcher');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Neil Gaiman');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Olga Lengyel');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Oscar Wilde');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Pam Munoz Ryan');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Patricia Posner');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Paula Hawkins');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Paulo Coelho');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'R.M.Ramero');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Ronald Dalh');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Ruth Rendell');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Sarah J. Maas');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Scott ODell');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Shelby Mahurin');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Shirley Jackson');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Sofia Lundberg');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Theresa Breslin');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Tom Angleberger');
INSERT INTO RJ_AUTHORS (author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'William Joyce');
INSERT INTO rj_authors(author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Quinn Ghost');
INSERT INTO rj_authors(author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Wade Nobody');
INSERT INTO rj_authors(author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Xenia Unused');
INSERT INTO rj_authors(author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Yara ZeroBooks');
INSERT INTO rj_authors(author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Zed NoBooks');
INSERT INTO rj_authors(author_id, author_name) VALUES (rj_seq_authors.NEXTVAL, 'Zoe NoBooks');
COMMIT;

-- populare cu date BOOKS 
INSERT INTO rj_books (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL, (SELECT author_id FROM rj_authors WHERE author_name='Neil Gaiman'), 'Coraline - Editia ilustrata', 'COR-ILL-001', 210, 2020, 'RO');

INSERT INTO rj_books (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL, (SELECT author_id FROM rj_authors WHERE author_name='Neil Gaiman'), 'Coraline - Special Edition', 'COR-SE-901', 180, 2024, 'EN');

INSERT INTO rj_books (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL, (SELECT author_id FROM rj_authors WHERE author_name='Neil Gaiman'), 'Coraline: Behind the Door', 'COR-BD-902', 140, 2021, 'EN');

INSERT INTO rj_books (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL, (SELECT author_id FROM rj_authors WHERE author_name='Neil Gaiman'), 'Coraline - Collector Notes', 'COR-CN-903', 110, 2020, 'RO');

INSERT INTO rj_books (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL, (SELECT author_id FROM rj_authors WHERE author_name='Neil Gaiman'), 'Coraline: The Graphic Novel', 'COR-GN-002', 160, 2019, 'EN');

INSERT INTO rj_books (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL, (SELECT author_id FROM rj_authors WHERE author_name='Neil Gaiman'), 'Coraline (Anniversary Edition)', 'COR-ANN-003', 200, 2022, 'EN');

INSERT INTO rj_books (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL, (SELECT author_id FROM rj_authors WHERE author_name='Neil Gaiman'), 'Coraline - Notes & Extras', 'COR-NTE-004', 120, 2021, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'R.M.Ramero'), 'Papusarul din Cracovia','PCR-2017-RO', 304, 2017, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Sarah J. Maas'), 'Orasul Semilunii. Casa Pamantului si a Sangelui','CC1-2020-RO', 816, 2020, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Kate Quinn'), 'Reteaua Alice','RA-2017-RO', 528, 2017, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Sofia Lundberg'), 'Caietul cu nume pierdute', NULL, 368, 2019, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Monica Sabolo'), 'Sora mea, Summer', NULL, 240, 2020, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Jasper DeWitt'), 'Pacientul','PAC-2020-RO', 256, 2020, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Greer Hendricks'), 'Fata Anonima', NULL, 400, 2019, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Shirley Jackson'), 'Casa Bantuita','CB-1959-RO', 208, 1959, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'H. D. Carlton'), 'Haunting Adeline', NULL, 640, 2021, 'EN');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Jorn Lier Horst'), 'Casa de Vacanta', NULL, 336, 2021, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Alexandra Bracken'), 'Minti Primejdioase','MP-2012-RO', 544, 2012, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Alexandra Bracken'), 'Niciodata Induplecate','NI-2013-RO', 496, 2013, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Alexandra Bracken'), 'Dupa Asfintit','DA-2014-RO', 560, 2014, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Ruth Rendell'), 'Cotloane Intunecate', NULL, 384, 1986, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Chris Colfer'), 'Taramul Povestilor. Vraja Dorintelor', NULL, 448, 2012, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Chris Colfer'), 'Taramul Povestilor. Intoarcerea Fermecatoarei', NULL, 496, 2013, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Guillermo C. Infante'), 'Trupuri divine', NULL, 224, 2019, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Florin Irimia'), 'Cateva lucruri despre tine', NULL, 176, 2021, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Lucy Strange'), 'Secretul din Padurea Privighetorii', NULL, 352, 2018, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Brain Tracy'),  'Incepe cu ce nu ti place', NULL, 144, 2007, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Kass Morgan'),  'The 100','T100-2013-EN', 336, 2013, 'EN');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Fabio Geda'), 'Focurile din Tegel', NULL, 320, 2012, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Fabio Geda'), 'Zorii din Alexandre Platz', NULL, 304, 2013, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Fabio Geda'), 'Batalia din Groupius', NULL, 288, 2014, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Fabio Geda'), 'Lupii din Brandenburg', NULL, 296, 2015, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Paulo Coelho'), 'Veronika se hotaraste sa moara','VER-1998-RO', 224, 1998, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Dan Brown'), 'Codul lui Da Vinci','CDV-2003-RO', 592, 2003, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Gayle Forman'), 'Daca as ramane', NULL, 256, 2009, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'John Boyne'), 'Baiatul cu pijamale in dungi', NULL, 224, 2006, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Tom Angleberger'), 'Curiosul caz a lui Origami Yoda', NULL, 160, 2010, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Neil Gaiman'), 'Coraline','COR-2002-RO', 208, 2002, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Paula Hawkins'), 'The Girl On The Train','TGOTT-2015-EN', 336, 2015, 'EN');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Michael Byrne'), 'Biletul de Loterie', NULL, 128, 2016, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Neil Gaiman'), 'Cartea Cimitirului','CCIM-2008-RO', 320, 2008, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Chris Columbus'), 'Casa secretelor, v1', NULL, 448, 2013, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Chris Columbus'), 'Casa secretelor, v2', NULL, 472, 2014, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Chris Columbus'), 'Casa secretelor, v3', NULL, 496, 2015, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Michael Ende'), 'Punci cu porunci', NULL, 192, 1977, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Madeleine LEngle'), 'O bucla in timp', NULL, 256, 1962, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Ji-li Jang'), 'Cravata Rosie', NULL, 240, 1997, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Pam Munoz Ryan'), 'Trandafirii din Mexic', NULL, 304, 2004, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Moony Witcher'), 'Fetita cele de a sasea luni', NULL, 288, 2002, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Moony Witcher'), 'Nina si misterul notei a opta', NULL, 320, 2003, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Moony Witcher'), 'Nina si blestemul sarpelui cu pene', NULL, 336, 2004, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Moony Witcher'), 'Nina si ochiul secret al Atlantidei', NULL, 352, 2005, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Moony Witcher'), 'Nina si numarul de aur', NULL, 368, 2006, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Christina Diaz Gonzalez'), 'Umbrela Rosie', NULL, 288, 2019, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Oscar Wilde'), 'Fantoma din Canterville', NULL, 112, 1887, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Katherine Arden'), 'Ursul si privighetoarea', NULL, 464, 2017, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Theresa Breslin'), 'Stapanul Viselor. Cosmarul', NULL, 256, 2006, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Scott ODell'), 'Insula delfinilor', NULL, 224, 1960, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Astrid Lindgen'), 'Pipi Sosetica', NULL, 176, 1945, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Antonie de Saint-Exupery'), 'Micul print', NULL, 96, 1943, 'FR');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'William Joyce'), 'Odiseea lui Ollie', NULL, 304, 2016, 'EN');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Ronald Dalh'), 'Marele Urias Prietenos', NULL, 224, 1982, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Markus Zusak'), 'Hotul de carti','HDC-2005-RO', 560, 2005, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Eddy de Wind'), 'Auschwitz, ultima statie', NULL, 352, 2020, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Joel C. Rosenberg'), 'Evadare de la Auschwitz', NULL, 384, 2014, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Patricia Posner'), 'Farmacistul de la Auschwitz', NULL, 432, 2021, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Ellie Midwood'), 'Violonista de la Auschwitz', NULL, 400, 2021, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Olga Lengyel'), 'Cuptoarele Mortii', NULL, 384, 1947, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Sarah J. Maas'), 'Orasul Semilunii. Casa Cerului si a Aerului','CC2-2022-RO', 720, 2022, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Holly Black'), 'The Stolen Heir','TSH-2023-EN', 368, 2023, 'EN');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Shelby Mahurin'), 'Sarpe si porumbel', NULL, 528, 2019, 'RO');

INSERT INTO RJ_BOOKS (book_id, author_id, title, isbn, pages_total, published_year, language_code)
VALUES (rj_seq_books.NEXTVAL,(SELECT author_id FROM RJ_AUTHORS WHERE author_name = 'Shelby Mahurin'), 'Sange si miere', NULL, 640, 2020, 'RO');

COMMIT;


-- populare cu date LIBRARY 
-- FINISHED (carti terminate)

INSERT INTO RJ_LIBRARY (entry_id, user_id, book_id, status, date_added, date_start, date_finish, current_page) VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Papusarul din Cracovia'),'FINISHED',SYSDATE-140,SYSDATE-120,SYSDATE-110,290);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Orasul Semilunii. Casa Pamantului si a Sangelui'),'FINISHED',SYSDATE-110,SYSDATE-90,SYSDATE-75,780);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Reteaua Alice'),'FINISHED',SYSDATE-95,SYSDATE-75,SYSDATE-73,410);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Caietul cu nume pierdute'),'FINISHED',SYSDATE-80,SYSDATE-62,SYSDATE-50,340);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Sora mea, Summer'),'FINISHED',SYSDATE-70,SYSDATE-54,SYSDATE-50,200);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Pacientul'),'FINISHED',SYSDATE-65,SYSDATE-46,SYSDATE-40,220);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Fata Anonima'),'FINISHED',SYSDATE-55,SYSDATE-38,SYSDATE-30,355);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Casa Bantuita'),'FINISHED',SYSDATE-48,SYSDATE-30,SYSDATE-10,170);

-- READING (carti in curs de citire)
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Coraline'),'READING',SYSDATE-15,SYSDATE-12,NULL,95);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Coraline - Editia ilustrata'),'READING',SYSDATE-8,SYSDATE-6,NULL,185);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Coraline: The Graphic Novel'),'READING',SYSDATE-10,SYSDATE-9,NULL,190);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Coraline (Anniversary Edition)'),'READING',SYSDATE-16,SYSDATE-14,NULL,150);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='Orasul Semilunii. Casa Cerului si a Aerului'),'READING',SYSDATE-22,SYSDATE-20,NULL,640);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'),(SELECT book_id FROM RJ_BOOKS WHERE title='The Stolen Heir'),'READING',SYSDATE-10,SYSDATE-6,NULL,320);

-- TO_READ (in biblioteca, necitite)
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL,(SELECT user_id FROM RJ_USERS WHERE username='alexandra'), (SELECT book_id FROM RJ_BOOKS WHERE title='Trupuri divine'), 'TO_READ', SYSDATE-25, NULL, NULL, 0);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL, (SELECT user_id FROM RJ_USERS WHERE username='alexandra'), (SELECT book_id FROM RJ_BOOKS WHERE title='Auschwitz, ultima statie'), 'TO_READ', SYSDATE-18, NULL, NULL, 0);
INSERT INTO RJ_LIBRARY VALUES (rj_seq_library.NEXTVAL, (SELECT user_id FROM RJ_USERS WHERE username='alexandra'), (SELECT book_id FROM RJ_BOOKS WHERE title='Veronika se hotaraste sa moara'), 'TO_READ', SYSDATE-14, NULL, NULL, 0);

--pentru Maria
INSERT INTO RJ_LIBRARY (entry_id, user_id, book_id, status, date_added, date_start, date_finish, current_page)
VALUES ( rj_seq_library.NEXTVAL, (SELECT user_id FROM RJ_USERS WHERE username='maria'), (SELECT book_id FROM RJ_BOOKS WHERE title='Codul lui Da Vinci'), 'FINISHED', SYSDATE-60, SYSDATE-55, SYSDATE-50, (SELECT pages_total FROM RJ_BOOKS WHERE title='Codul lui Da Vinci'));

INSERT INTO RJ_LIBRARY (entry_id, user_id, book_id, status, date_added, date_start, date_finish, current_page)
VALUES ( rj_seq_library.NEXTVAL, (SELECT user_id FROM RJ_USERS WHERE username='maria'), (SELECT book_id FROM RJ_BOOKS WHERE title='Hotul de carti'), 'TO_READ', SYSDATE-5, NULL, NULL, 0);

--pentru MeNotKnow
INSERT INTO RJ_LIBRARY (entry_id, user_id, book_id, status, date_added, date_start, date_finish, current_page)
VALUES ( rj_seq_library.NEXTVAL, (SELECT user_id FROM RJ_USERS WHERE username='MeNotKnow'), (SELECT book_id FROM RJ_BOOKS WHERE title='Casa secretelor, v1'), 'READING', SYSDATE-12, SYSDATE-10, NULL, 120);

INSERT INTO RJ_LIBRARY (entry_id, user_id, book_id, status, date_added, date_start, date_finish, current_page)
VALUES ( rj_seq_library.NEXTVAL, (SELECT user_id FROM RJ_USERS WHERE username='MeNotKnow'), (SELECT book_id FROM RJ_BOOKS WHERE title='Micul print'), 'TO_READ', SYSDATE-3, NULL, NULL, 0);

COMMIT;

-- exemplu pentru truchiere
-- populare cu un set initial pentru READING_SESSIONS
INSERT INTO RJ_READING_SESSIONS (session_id, entry_id, start_ts, end_ts, pages_read, minutes_read)
SELECT rj_seq_sessions.NEXTVAL, entry_id, SYSTIMESTAMP - INTERVAL '15' DAY, SYSTIMESTAMP - INTERVAL '15' DAY + INTERVAL '45' MINUTE, 40, 45
FROM RJ_LIBRARY
WHERE status = 'FINISHED' AND ROWNUM <= 20;

--  TRUNCATE READING_SESSIONS
TRUNCATE TABLE RJ_READING_SESSIONS;

--  Verificare ca s-a golit READING_SESSIONS
SELECT COUNT(*) AS nr_sesiuni_dupa_truncate FROM RJ_READING_SESSIONS;

-- populare efectiva cu date pentru READING_SESSIONS
INSERT INTO rj_reading_sessions (session_id, entry_id, start_ts, end_ts, pages_read, minutes_read)
VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Papusarul din Cracovia'),SYSTIMESTAMP-INTERVAL'110'DAY(3),SYSTIMESTAMP-INTERVAL'110'DAY(3)+INTERVAL'55'MINUTE,48,55);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Papusarul din Cracovia'),SYSTIMESTAMP-INTERVAL'109'DAY(3),SYSTIMESTAMP-INTERVAL'109'DAY(3)+INTERVAL'35'MINUTE,28,35);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Papusarul din Cracovia'),SYSTIMESTAMP-INTERVAL'107'DAY(3),SYSTIMESTAMP-INTERVAL'107'DAY(3)+INTERVAL'60'MINUTE,52,60);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Papusarul din Cracovia'),SYSTIMESTAMP-INTERVAL'106'DAY(3),SYSTIMESTAMP-INTERVAL'106'DAY(3)+INTERVAL'25'MINUTE,20,25);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Orasul Semilunii. Casa Pamantului si a Sangelui'),SYSTIMESTAMP-INTERVAL'90'DAY,SYSTIMESTAMP-INTERVAL'90'DAY+INTERVAL'50'MINUTE,40,50);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Orasul Semilunii. Casa Pamantului si a Sangelui'),SYSTIMESTAMP-INTERVAL'89'DAY,SYSTIMESTAMP-INTERVAL'89'DAY+INTERVAL'42'MINUTE,35,42);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Orasul Semilunii. Casa Pamantului si a Sangelui'),SYSTIMESTAMP-INTERVAL'88'DAY,SYSTIMESTAMP-INTERVAL'88'DAY+INTERVAL'65'MINUTE,55,65);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Orasul Semilunii. Casa Pamantului si a Sangelui'),SYSTIMESTAMP-INTERVAL'86'DAY,SYSTIMESTAMP-INTERVAL'86'DAY+INTERVAL'30'MINUTE,22,30);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Reteaua Alice'),SYSTIMESTAMP-INTERVAL'75'DAY,SYSTIMESTAMP-INTERVAL'75'DAY+INTERVAL'45'MINUTE,36,45);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Reteaua Alice'),SYSTIMESTAMP-INTERVAL'74'DAY,SYSTIMESTAMP-INTERVAL'74'DAY+INTERVAL'35'MINUTE,26,35);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Reteaua Alice'),SYSTIMESTAMP-INTERVAL'72'DAY,SYSTIMESTAMP-INTERVAL'72'DAY+INTERVAL'55'MINUTE,44,55);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Reteaua Alice'),SYSTIMESTAMP-INTERVAL'71'DAY,SYSTIMESTAMP-INTERVAL'71'DAY+INTERVAL'25'MINUTE,18,25);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Caietul cu nume pierdute'),SYSTIMESTAMP-INTERVAL'62'DAY,SYSTIMESTAMP-INTERVAL'62'DAY+INTERVAL'40'MINUTE,30,40);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Caietul cu nume pierdute'),SYSTIMESTAMP-INTERVAL'61'DAY,SYSTIMESTAMP-INTERVAL'61'DAY+INTERVAL'28'MINUTE,20,28);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Caietul cu nume pierdute'),SYSTIMESTAMP-INTERVAL'60'DAY,SYSTIMESTAMP-INTERVAL'60'DAY+INTERVAL'60'MINUTE,50,60);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Caietul cu nume pierdute'),SYSTIMESTAMP-INTERVAL'58'DAY,SYSTIMESTAMP-INTERVAL'58'DAY+INTERVAL'22'MINUTE,16,22);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Sora mea, Summer'),SYSTIMESTAMP-INTERVAL'54'DAY,SYSTIMESTAMP-INTERVAL'54'DAY+INTERVAL'35'MINUTE,26,35);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Sora mea, Summer'),SYSTIMESTAMP-INTERVAL'53'DAY,SYSTIMESTAMP-INTERVAL'53'DAY+INTERVAL'45'MINUTE,34,45);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Sora mea, Summer'),SYSTIMESTAMP-INTERVAL'52'DAY,SYSTIMESTAMP-INTERVAL'52'DAY+INTERVAL'30'MINUTE,22,30);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Sora mea, Summer'),SYSTIMESTAMP-INTERVAL'50'DAY,SYSTIMESTAMP-INTERVAL'50'DAY+INTERVAL'55'MINUTE,48,55);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Pacientul'),SYSTIMESTAMP-INTERVAL'46'DAY,SYSTIMESTAMP-INTERVAL'46'DAY+INTERVAL'25'MINUTE,18,25);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Pacientul'),SYSTIMESTAMP-INTERVAL'45'DAY,SYSTIMESTAMP-INTERVAL'45'DAY+INTERVAL'38'MINUTE,28,38);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Pacientul'),SYSTIMESTAMP-INTERVAL'44'DAY,SYSTIMESTAMP-INTERVAL'44'DAY+INTERVAL'50'MINUTE,40,50);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Pacientul'),SYSTIMESTAMP-INTERVAL'43'DAY,SYSTIMESTAMP-INTERVAL'43'DAY+INTERVAL'30'MINUTE,22,30);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Fata Anonima'),SYSTIMESTAMP-INTERVAL'38'DAY,SYSTIMESTAMP-INTERVAL'38'DAY+INTERVAL'35'MINUTE,26,35);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Fata Anonima'),SYSTIMESTAMP-INTERVAL'37'DAY,SYSTIMESTAMP-INTERVAL'37'DAY+INTERVAL'45'MINUTE,34,45);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Fata Anonima'),SYSTIMESTAMP-INTERVAL'35'DAY,SYSTIMESTAMP-INTERVAL'35'DAY+INTERVAL'30'MINUTE,22,30);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Fata Anonima'),SYSTIMESTAMP-INTERVAL'34'DAY,SYSTIMESTAMP-INTERVAL'34'DAY+INTERVAL'55'MINUTE,48,55);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Casa Bantuita'),SYSTIMESTAMP-INTERVAL'30'DAY,SYSTIMESTAMP-INTERVAL'30'DAY+INTERVAL'20'MINUTE,14,20);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Casa Bantuita'),SYSTIMESTAMP-INTERVAL'29'DAY,SYSTIMESTAMP-INTERVAL'29'DAY+INTERVAL'32'MINUTE,22,32);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Casa Bantuita'),SYSTIMESTAMP-INTERVAL'28'DAY,SYSTIMESTAMP-INTERVAL'28'DAY+INTERVAL'40'MINUTE,28,40);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Casa Bantuita'),SYSTIMESTAMP-INTERVAL'26'DAY,SYSTIMESTAMP-INTERVAL'26'DAY+INTERVAL'50'MINUTE,36,50);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline - Editia ilustrata'),SYSTIMESTAMP-INTERVAL'6'DAY,SYSTIMESTAMP-INTERVAL'6'DAY+INTERVAL'30'MINUTE,20,30);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline - Editia ilustrata'),SYSTIMESTAMP-INTERVAL'5'DAY,SYSTIMESTAMP-INTERVAL'5'DAY+INTERVAL'22'MINUTE,12,22);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline - Editia ilustrata'),SYSTIMESTAMP-INTERVAL'4'DAY,SYSTIMESTAMP-INTERVAL'4'DAY+INTERVAL'45'MINUTE,34,45);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline - Editia ilustrata'),SYSTIMESTAMP-INTERVAL'2'DAY,SYSTIMESTAMP-INTERVAL'2'DAY+INTERVAL'18'MINUTE,10,18);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline: The Graphic Novel'),SYSTIMESTAMP-INTERVAL'9'DAY,SYSTIMESTAMP-INTERVAL'9'DAY+INTERVAL'20'MINUTE,14,20);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline: The Graphic Novel'),SYSTIMESTAMP-INTERVAL'7'DAY,SYSTIMESTAMP-INTERVAL'7'DAY+INTERVAL'33'MINUTE,24,33);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline: The Graphic Novel'),SYSTIMESTAMP-INTERVAL'3'DAY,SYSTIMESTAMP-INTERVAL'3'DAY+INTERVAL'27'MINUTE,18,27);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline: The Graphic Novel'),SYSTIMESTAMP-INTERVAL'1'DAY,SYSTIMESTAMP-INTERVAL'1'DAY+INTERVAL'40'MINUTE,30,40);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='Coraline - Editia ilustrata'), SYSTIMESTAMP-INTERVAL'3'DAY, SYSTIMESTAMP-INTERVAL'3'DAY+INTERVAL'50'MINUTE, 140, 50);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL, (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id  WHERE u.username='alexandra' AND b.title='Papusarul din Cracovia'), SYSTIMESTAMP-INTERVAL '105' DAY(3), SYSTIMESTAMP-INTERVAL'105' DAY(3)+INTERVAL'70'MINUTE, 190, 70);
INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL, (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id WHERE u.username='alexandra' AND b.title='The Stolen Heir'), SYSTIMESTAMP-INTERVAL'7'DAY, SYSTIMESTAMP-INTERVAL'7'DAY+INTERVAL'30' MINUTE, 120, 30);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,
(SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
  WHERE u.username='alexandra' AND b.title='Coraline'),
 SYSTIMESTAMP-INTERVAL'11'DAY, SYSTIMESTAMP-INTERVAL'11'DAY+INTERVAL'35'MINUTE, 22, 35);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,
 (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
  WHERE u.username='alexandra' AND b.title='Coraline (Anniversary Edition)'),
 SYSTIMESTAMP-INTERVAL'13'DAY, SYSTIMESTAMP-INTERVAL'13'DAY+INTERVAL'40'MINUTE, 28, 40);

INSERT INTO rj_reading_sessions VALUES (rj_seq_sessions.NEXTVAL,
 (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
  WHERE u.username='alexandra' AND b.title='Orasul Semilunii. Casa Cerului si a Aerului'),
 SYSTIMESTAMP-INTERVAL'19'DAY, SYSTIMESTAMP-INTERVAL'19'DAY+INTERVAL'50'MINUTE, 32, 50);

-- Maria
INSERT INTO RJ_READING_SESSIONS (session_id, entry_id, start_ts, end_ts, pages_read, minutes_read)
VALUES ( rj_seq_sessions.NEXTVAL, 
  (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
   WHERE u.username='maria' AND b.title='Codul lui Da Vinci'),
  SYSTIMESTAMP-INTERVAL'54'DAY, SYSTIMESTAMP-INTERVAL'54'DAY + INTERVAL'45'MINUTE, 55, 45);

INSERT INTO RJ_READING_SESSIONS VALUES ( rj_seq_sessions.NEXTVAL,
  (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
   WHERE u.username='maria' AND b.title='Codul lui Da Vinci'),
  SYSTIMESTAMP-INTERVAL'52'DAY, SYSTIMESTAMP-INTERVAL'52'DAY + INTERVAL'40'MINUTE, 45, 40);

INSERT INTO RJ_READING_SESSIONS VALUES (
  rj_seq_sessions.NEXTVAL,
  (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
   WHERE u.username='maria' AND b.title='Codul lui Da Vinci'),
  SYSTIMESTAMP-INTERVAL'51'DAY, SYSTIMESTAMP-INTERVAL'51'DAY + INTERVAL'50'MINUTE, 40, 50);

INSERT INTO RJ_READING_SESSIONS VALUES ( rj_seq_sessions.NEXTVAL,
  (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
   WHERE u.username='maria' AND b.title='Hotul de carti'),
  SYSTIMESTAMP-INTERVAL'17'DAY, SYSTIMESTAMP-INTERVAL'17'DAY + INTERVAL'35'MINUTE, 34, 35);

INSERT INTO RJ_READING_SESSIONS VALUES ( rj_seq_sessions.NEXTVAL,
  (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
   WHERE u.username='maria' AND b.title='Hotul de carti'),
  SYSTIMESTAMP-INTERVAL'15'DAY, SYSTIMESTAMP-INTERVAL'15'DAY + INTERVAL'30'MINUTE, 28, 30);

INSERT INTO RJ_READING_SESSIONS VALUES ( rj_seq_sessions.NEXTVAL,
  (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
   WHERE u.username='maria' AND b.title='Hotul de carti'),
  SYSTIMESTAMP-INTERVAL'12'DAY, SYSTIMESTAMP-INTERVAL'12'DAY + INTERVAL'32'MINUTE, 30, 32);

--MeNotKnow
INSERT INTO RJ_READING_SESSIONS VALUES ( rj_seq_sessions.NEXTVAL,
  (SELECT l.entry_id  FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
   WHERE u.username='MeNotKnow' AND b.title='Casa secretelor, v1'),
  SYSTIMESTAMP-INTERVAL'9'DAY, SYSTIMESTAMP-INTERVAL'9'DAY + INTERVAL'28'MINUTE, 26, 28);

INSERT INTO RJ_READING_SESSIONS VALUES ( rj_seq_sessions.NEXTVAL,
  (SELECT l.entry_id FROM rj_library l JOIN rj_users u ON u.user_id=l.user_id JOIN rj_books b ON b.book_id=l.book_id
   WHERE u.username='MeNotKnow' AND b.title='Casa secretelor, v1'),
  SYSTIMESTAMP-INTERVAL'7'DAY, SYSTIMESTAMP-INTERVAL'7'DAY + INTERVAL'34'MINUTE, 34, 34);

COMMIT;

-- vizualizare tabele
SELECT * FROM rj_users;
SELECT * FROM rj_authors;
SELECT * FROM rj_books;
SELECT * FROM rj_library;
SELECT * FROM rj_reading_sessions;


-- detectare progres lectura anomalii
CREATE OR REPLACE VIEW rj_v_anomalii AS
WITH sess AS (
  SELECT entry_id, SUM(pages_read) AS pages_read_sum
  FROM rj_reading_sessions
  GROUP BY entry_id
)
SELECT u.username, a.author_name, b.title, b.pages_total,
       l.current_page,
       NVL(sess.pages_read_sum, 0) AS pages_read_sum,
       CASE
         WHEN l.current_page > b.pages_total THEN 'CURRENT_PAGE_GT_TOTAL'
         WHEN NVL(sess.pages_read_sum, 0) > b.pages_total THEN 'SESSIONS_SUM_GT_TOTAL'
         WHEN l.status = 'FINISHED' AND l.current_page < b.pages_total THEN 'FINISHED_BUT_NOT_AT_END'
         WHEN l.status = 'READING'  AND l.current_page = b.pages_total THEN 'READING_BUT_AT_END'
         ELSE 'OK'
       END AS anomaly_flag
FROM rj_library l
JOIN rj_users u   ON u.user_id = l.user_id
JOIN rj_books b   ON b.book_id = l.book_id
JOIN rj_authors a ON a.author_id = b.author_id
LEFT JOIN sess ON sess.entry_id = l.entry_id
WHERE l.status IN ('READING','FINISHED');

--vizualizare view anomalii
SELECT * FROM rj_v_anomalii  
ORDER BY username, anomaly_flag, title;

-- verificare date ce urmeaza a fi modificate
SELECT l.entry_id, b.title, l.current_page, b.pages_total, l.date_finish FROM rj_library l
JOIN rj_books b ON b.book_id = l.book_id
WHERE l.status = 'FINISHED' AND l.current_page <> b.pages_total
ORDER BY l.entry_id;

--update date (se corecteaza datele unde cartea este terminata dar numarul de pagini este incorect si lipseste data de finalizare)
UPDATE RJ_LIBRARY l
SET (l.current_page, l.date_finish) = (SELECT b.pages_total, NVL(l.date_finish, SYSDATE) FROM RJ_BOOKS b WHERE b.book_id = l.book_id)
WHERE l.status = 'FINISHED' AND EXISTS ( SELECT 1 FROM RJ_BOOKS b WHERE b.book_id = l.book_id AND l.current_page <> b.pages_total);

-- verificare ca datele au fost modificate
SELECT l.entry_id, b.title, l.current_page, b.pages_total, l.date_finish FROM rj_library l
JOIN rj_books b ON b.book_id = l.book_id
WHERE l.status = 'FINISHED' AND l.current_page <> b.pages_total
ORDER BY l.entry_id;

-- update (se corecteaza datele unde cartea este reading dar s-a depasit numarul de pagini ale cartii )
UPDATE RJ_LIBRARY l
SET l.current_page = ( SELECT b.pages_total FROM RJ_BOOKS b WHERE b.book_id = l.book_id ), l.status = 'FINISHED', l.date_finish = NVL(l.date_finish, SYSDATE)
WHERE EXISTS ( SELECT 1 FROM RJ_BOOKS b WHERE b.book_id = l.book_id AND l.current_page >= b.pages_total);


-- creare VIEW
CREATE VIEW rj_v_library_details AS
SELECT u.username, a.author_name, b.title, b.pages_total, l.status, l.date_added, l.date_start, l.date_finish, l.current_page
FROM rj_library l
JOIN rj_users u   ON u.user_id = l.user_id
JOIN rj_books b   ON b.book_id = l.book_id
JOIN rj_authors a ON a.author_id = b.author_id;

--vizualizare view
SELECT * FROM rj_v_library_details;

-- modificare VIEW
CREATE OR REPLACE VIEW rj_v_library_details AS
SELECT u.username, a.author_name, b.title, b.pages_total, l.status, l.current_page, (b.pages_total - l.current_page) AS pages_remaining
FROM rj_library l
JOIN rj_users u   ON u.user_id = l.user_id
JOIN rj_books b   ON b.book_id = l.book_id
JOIN rj_authors a ON a.author_id = b.author_id;

--vizualizare view
SELECT * FROM rj_v_library_details;

--creare SINONIM
CREATE SYNONYM rj_lib FOR rj_library;

-- creare INDEX
CREATE INDEX rj_books_title_ix ON rj_books(title);

-- test existenta indecsi
SELECT index_name, table_name, uniqueness
FROM user_indexes
WHERE index_name LIKE 'RJ_%'
ORDER BY index_name;

-- modificare INDEX
ALTER INDEX rj_books_title_ix REBUILD;

-- test existenta view-uri
SELECT view_name
FROM user_views
WHERE view_name LIKE 'RJ_%'
ORDER BY view_name;

-- test existenta sinonime 
SELECT synonym_name, table_name
FROM user_synonyms
WHERE synonym_name LIKE 'RJ_%'
ORDER BY synonym_name;

-- verificare ca datele care urmeaza a fi sterse exista
SELECT a.author_id, a.author_name FROM rj_authors a
WHERE NOT EXISTS (SELECT 1 FROM rj_books b WHERE b.author_id = a.author_id) AND REGEXP_LIKE(a.author_name, '^(Q|W|X|Y|Z)', 'i')
ORDER BY a.author_id;

--delete date
DELETE FROM RJ_AUTHORS a
WHERE NOT EXISTS ( SELECT 1 FROM RJ_BOOKS b WHERE b.author_id = a.author_id) AND REGEXP_LIKE(a.author_name, '^(Q|W|X|Y|Z)', 'i');

--verificare ca datele au fost sterse
SELECT a.author_id, a.author_name FROM rj_authors a
WHERE NOT EXISTS (SELECT 1 FROM rj_books b WHERE b.author_id = a.author_id) AND REGEXP_LIKE(a.author_name, '^(Q|W|X|Y|Z)', 'i')
ORDER BY a.author_id;

-- verificare date pentru merge
SELECT l.entry_id, b.title, l.status, l.current_page, l.date_start FROM rj_library l
JOIN rj_books b ON b.book_id = l.book_id
WHERE l.user_id = (SELECT user_id FROM rj_users WHERE username='alexandra') AND b.title LIKE '%Coraline%'
ORDER BY l.entry_id;

--merge
MERGE INTO RJ_LIBRARY l
USING (
  SELECT u.user_id, b.book_id, 'TO_READ' AS status FROM RJ_USERS u
  JOIN RJ_BOOKS b ON b.title LIKE '%Coraline%'
  WHERE u.username = 'alexandra'
) src
ON (l.user_id = src.user_id AND l.book_id = src.book_id)
WHEN MATCHED THEN UPDATE SET 
            l.current_page = CASE
                                   WHEN l.status = 'TO_READ' THEN l.current_page
                                   ELSE GREATEST(l.current_page, 25)
                                 END,
                l.date_start   = CASE
                                   WHEN l.status = 'TO_READ' THEN l.date_start
                                   ELSE NVL(l.date_start, SYSDATE)
                                 END
WHEN NOT MATCHED THEN INSERT (entry_id, user_id, book_id, status, date_added, date_start, current_page)
                      VALUES (rj_seq_library.NEXTVAL, src.user_id, src.book_id, 'TO_READ', SYSDATE, NULL, 0);

--verificare merge
SELECT l.entry_id, b.title, l.status, l.current_page, l.date_start FROM rj_library l
JOIN rj_books b ON b.book_id = l.book_id
WHERE l.user_id = (SELECT user_id FROM rj_users WHERE username='alexandra') AND b.title LIKE '%Coraline%'
ORDER BY l.entry_id;

--top autori dupa pagini citite
CREATE OR REPLACE VIEW rj_v_top_authors AS
WITH author_pages AS (
  SELECT a.author_id, a.author_name, SUM(rs.pages_read) AS pages_read_total
  FROM rj_reading_sessions rs
  JOIN rj_library l ON l.entry_id = rs.entry_id
  JOIN rj_books b   ON b.book_id = l.book_id
  JOIN rj_authors a ON a.author_id = b.author_id
  GROUP BY a.author_id, a.author_name
),
tot AS ( SELECT SUM(pages_read_total) AS grand_total FROM author_pages)
SELECT ap.author_name, ap.pages_read_total, ROUND(100 * ap.pages_read_total / NULLIF(t.grand_total, 0), 2) AS pct_of_all_pages,
        DENSE_RANK() OVER (ORDER BY ap.pages_read_total DESC) AS rk
FROM author_pages ap
CROSS JOIN tot t;

--vizualizare view
SELECT * FROM rj_v_top_authors
ORDER BY rk, author_name;

--streak de lectura
CREATE OR REPLACE VIEW rj_v_streak AS
WITH s AS (
  SELECT u.user_id, u.username,TRUNC(rs.start_ts) AS day_read
  FROM rj_users u
  JOIN rj_library l ON l.user_id = u.user_id
  JOIN rj_reading_sessions rs ON rs.entry_id = l.entry_id
  GROUP BY u.user_id, u.username, TRUNC(rs.start_ts)
),
g AS (SELECT s.*,(day_read - ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY day_read)) AS grp FROM s)
SELECT username, MIN(day_read) AS streak_start, MAX(day_read) AS streak_end, COUNT(*) AS days_in_streak
FROM g
GROUP BY username, grp
HAVING COUNT(*) >= 3;

--vizualizare view
SELECT * FROM rj_v_streak 
ORDER BY days_in_streak DESC, username;

--carti care pot fi terminate curand
WITH pace AS (
  SELECT l.entry_id, AVG(rs.pages_read / NULLIF(rs.minutes_read, 0)) AS pages_per_min
  FROM rj_library l
  JOIN rj_reading_sessions rs ON rs.entry_id = l.entry_id
  WHERE rs.minutes_read > 0
  GROUP BY l.entry_id
),
base AS (
  SELECT u.username, a.author_name, b.title, l.entry_id, l.current_page, b.pages_total, (b.pages_total - l.current_page) AS pages_remaining, NVL(p.pages_per_min, 0) AS pages_per_min
  FROM rj_library l
  JOIN rj_users u   ON u.user_id = l.user_id
  JOIN rj_books b   ON b.book_id = l.book_id
  JOIN rj_authors a ON a.author_id = b.author_id
  LEFT JOIN pace p  ON p.entry_id = l.entry_id
  WHERE l.status = 'READING'
)
SELECT username, author_name, title, pages_total, current_page, pages_remaining, ROUND(pages_per_min, 3) AS pages_per_min,
       CASE
         WHEN pages_per_min = 0 THEN NULL
         ELSE CEIL(pages_remaining / (pages_per_min * 30)) 
       END AS est_days_if_30min_day
FROM base
WHERE pages_remaining BETWEEN 1 AND 120
  AND (pages_per_min = 0 OR CEIL(pages_remaining / (pages_per_min * 30)) <= 7)
ORDER BY est_days_if_30min_day NULLS LAST, pages_remaining, username, title;


--biblioteca detaliata
SELECT u.username, a.author_name, b.title, l.status, l.date_added, l.date_start, l.date_finish, l.current_page, b.pages_total,
       (SELECT COUNT(*) FROM rj_reading_sessions rs WHERE rs.entry_id = l.entry_id) AS sessions_cnt,
       (SELECT NVL(SUM(rs.minutes_read),0) FROM rj_reading_sessions rs WHERE rs.entry_id = l.entry_id) AS total_minutes,
       (SELECT NVL(SUM(rs.pages_read),0)  FROM rj_reading_sessions rs  WHERE rs.entry_id = l.entry_id) AS total_pages_read,
       (SELECT MAX(rs.start_ts) FROM rj_reading_sessions rs WHERE rs.entry_id = l.entry_id) AS last_session_start
FROM rj_library l
JOIN rj_users u   ON u.user_id = l.user_id
JOIN rj_books b   ON b.book_id = l.book_id
JOIN rj_authors a ON a.author_id = b.author_id
WHERE u.username = 'alexandra' AND l.status IN ('TO_READ','READING','FINISHED')
ORDER BY
  CASE l.status WHEN 'READING' THEN 1 WHEN 'TO_READ' THEN 2 ELSE 3 END, last_session_start DESC NULLS LAST, b.title;
