--task 1.1
    create table lab5.employees (
    employee_id integer,
    first_name text,
    last_name text,
    age integer check(age>=18 and age<=65),
    salary numeric check(salary>0)

);
-- task 1.2
    create table lab5.products_catalog(
    product_id integer,
    product_name text,
    regular_price numeric,
    discount_price numeric,
    constraint valid_discount check(regular_price>0 and discount_price>0 and discount_price<regular_price)
);
-- task 1.3
    create table lab5.bookings(
        booking_id integer,
        check_in_date date,
        check_out_date date,
        num_guests integer,
        constraint valid_num_guests check(num_guests between 1 and 10),
        constraint valid_date check( check_out_date > check_in_date)
    );
--task 4.1
    create table lab5.customers(
        customer_id integer not null,
        email text not null,
        phone text ,
        registration_date date not null
    );
--task 4.2
    create table lab5.inventory(
        item_id integer not null,
        item_name text not null,
        quantity integer not null check(quantity>=0),
        unit_price numeric not null check(unit_price>0),
        last_updated timestamp not null

    );
--task 4.3
INSERT INTO lab5.inventory
    (item_id, item_name, quantity, unit_price, last_updated)
VALUES
    (1, 'Laptop', 10, 350000, CURRENT_TIMESTAMP);

INSERT INTO lab5.inventory
    (item_id, item_name, quantity, unit_price, last_updated)
VALUES
    (2, NULL, 5, 100000, CURRENT_TIMESTAMP);

--task 3.1
create table lab5.users(
    user_id integer,
    username text unique,
    email text unique,
    created_at timestamp
);
INSERT INTO lab5.users
    (user_id, username, email, created_at)
VALUES
    (1, 'ali123', 'ali@gmail.com', CURRENT_TIMESTAMP),
    (2, 'dana456', 'dana@gmail.com', CURRENT_TIMESTAMP);
--task 3.2
create table lab5.course_enrollments(
    enrollment_id integer,
    student_id integer,
    course_code text,
    semester text,
    constraint un unique(student_id,course_code,semester)
);
--task 3.3


ALTER TABLE lab5.users
ADD CONSTRAINT unique_username UNIQUE (username);

ALTER TABLE lab5.users
ADD CONSTRAINT unique_email UNIQUE (email);
--task 4.1
create table lab5.departments(
    dept_id int primary key,
    dept_name text not null,
    location text
);

INSERT INTO lab5.departments (dept_id, dept_name, location)
VALUES
    (1, 'IT', 'Almaty'),
    (2, 'Finance', 'Astana'),
    (3, 'HR', 'Almaty');

INSERT INTO lab5.departments (dept_id, dept_name, location)
VALUES
    (1, 'hr', 'Almaty');
--4.2
create table lab5.student_courses(
    student_id integer,
    course_id integer,
    enrollment_date date,
    grade numeric,
    PRIMARY KEY (student_id, course_id)
);
--task 4.3
--1. UNIQUE — prohibits duplicate values. A table can have multiple UNIQUE constraints.
--2. PRIMARY KEY — uniquely identifies each row and cannot be NULL. A table can have only one PRIMARY KEY.
--3. Single PRIMARY KEY — consists of a single column.
--4. Composite PRIMARY KEY — consists of two or more columns.
--5. One PRIMARY KEY and multiple UNIQUE constraints — yes, this is possible.
--task 5.1
create table lab5.employees_dept(
    emp_id integer primary key ,
    emp_name text not null,
    dept_id integer references lab5.departments(dept_id),
    hire_date date
);

INSERT INTO lab5.employees_dept
    (emp_id, emp_name, dept_id, hire_date)
VALUES
    (1, 'Ali', 1, CURRENT_DATE);

INSERT INTO lab5.employees_dept
    (emp_id, emp_name, dept_id, hire_date)
VALUES
    (3, 'Arman', 99, CURRENT_DATE);
--5.2
CREATE TABLE lab5.authors (
    author_id INTEGER PRIMARY KEY,
    author_name TEXT NOT NULL,
    country TEXT
);

CREATE TABLE lab5.publishers (
    publisher_id INTEGER PRIMARY KEY,
    publisher_name TEXT NOT NULL,
    country TEXT
);

CREATE TABLE lab5.books (
    book_id INTEGER PRIMARY KEY,
    title TEXT NOT NULL,
    author_id INTEGER REFERENCES lab5.authors(author_id),
    publisher_id INTEGER REFERENCES lab5.publishers(publisher_id),
    isbn TEXT UNIQUE
);
INSERT INTO lab5.authors
    (author_id, author_name, country)
VALUES
    (1, 'Haruki Murakami', 'Japan'),
    (2, 'Fyodor Dostoevsky', 'Russia'),
    (3, 'Jane Austen', 'England');

INSERT INTO lab5.books
    (book_id, title, author_id, publisher_id, isbn)
VALUES
    (1, 'Norwegian Wood', 1, 1, '9780375704024'),
    (2, 'Crime and Punishment', 2, 2, '9780140449136'),
    (3, 'Pride and Prejudice', 3, 3, '9780199535569');

--task 5.3
CREATE TABLE lab5.categories (
    category_id INTEGER PRIMARY KEY,
    category_name TEXT NOT NULL
);

CREATE TABLE lab5.products_fk (
    product_id INTEGER PRIMARY KEY,
    product_name TEXT NOT NULL,
    category_id INTEGER REFERENCES lab5.categories(category_id)
        ON DELETE RESTRICT
);

CREATE TABLE lab5.orders (
    order_id INTEGER PRIMARY KEY,
    order_date DATE NOT NULL
);

CREATE TABLE lab5.order_items (
    item_id INTEGER PRIMARY KEY,
    order_id INTEGER REFERENCES lab5.orders(order_id)
        ON DELETE CASCADE,
    product_id INTEGER REFERENCES lab5.products_fk(product_id),
    quantity INTEGER CHECK (quantity > 0)
);

INSERT INTO lab5.categories
VALUES (1, 'Electronics');

INSERT INTO lab5.products_fk
VALUES (1, 'Laptop', 1);

DELETE FROM lab5.categories
WHERE category_id = 1;

INSERT INTO lab5.orders
VALUES (1, CURRENT_DATE);

INSERT INTO lab5.order_items
VALUES (1, 1, 1, 2);

DELETE FROM lab5.orders
WHERE order_id = 1;

--task 6

CREATE TABLE lab5.shop_customers (
    customer_id INTEGER PRIMARY KEY,
    customer_name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE
);

CREATE TABLE lab5.shop_products (
    product_id INTEGER PRIMARY KEY,
    product_name TEXT NOT NULL,
    price NUMERIC NOT NULL CHECK (price >= 0),
    stock INTEGER NOT NULL CHECK (stock >= 0)
);

CREATE TABLE lab5.shop_orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL
        REFERENCES lab5.shop_customers(customer_id)
        ON DELETE RESTRICT,
    order_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status TEXT NOT NULL
        CHECK (status IN (
            'pending',
            'processing',
            'shipped',
            'delivered',
            'cancelled'
        ))
);

CREATE TABLE lab5.shop_order_details (
    order_detail_id INTEGER PRIMARY KEY,
    order_id INTEGER NOT NULL
        REFERENCES lab5.shop_orders(order_id)
        ON DELETE CASCADE,
    product_id INTEGER NOT NULL
        REFERENCES lab5.shop_products(product_id)
        ON DELETE RESTRICT,
    quantity INTEGER NOT NULL CHECK (quantity > 0)
);

INSERT INTO lab5.shop_customers
VALUES
    (1, 'Ali', 'ali@example.com'),
    (2, 'Dana', 'dana@example.com'),
    (3, 'Aruzhan', 'aru@example.com'),
    (4, 'Timur', 'timur@example.com'),
    (5, 'Madina', 'madina@example.com');

INSERT INTO lab5.shop_products
VALUES
    (1, 'Laptop', 350000, 10),
    (2, 'Mouse', 5000, 50),
    (3, 'Keyboard', 12000, 30),
    (4, 'Monitor', 90000, 15),
    (5, 'Headphones', 25000, 20);

INSERT INTO lab5.shop_orders
    (order_id, customer_id, status)
VALUES
    (1, 1, 'pending'),
    (2, 2, 'processing'),
    (3, 3, 'shipped'),
    (4, 4, 'delivered'),
    (5, 5, 'cancelled');

INSERT INTO lab5.shop_order_details
VALUES
    (1, 1, 1, 1),
    (2, 1, 2, 2),
    (3, 2, 3, 1),
    (4, 3, 4, 1),
    (5, 4, 5, 2);

SELECT * FROM lab5.shop_customers;
SELECT * FROM lab5.shop_products;
SELECT * FROM lab5.shop_orders;
SELECT * FROM lab5.shop_order_details;