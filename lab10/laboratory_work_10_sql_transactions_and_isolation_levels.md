# Laboratory Work №10: SQL Transactions and Isolation Levels

- **Student:** Bakytnur Akbota
- **Group:** 16-17
- **DBMS:** PostgreSQL

## 1. Objective
To study the concepts of database transactions, understand ACID properties, learn how to use `COMMIT`, `ROLLBACK`, and `SAVEPOINT` statements, and explore different transaction isolation levels and concurrency phenomena in SQL/PostgreSQL.

## 2. Theoretical Background

### 2.1 What is a Transaction?
A transaction is a sequence of one or more SQL operations executed as a single logical unit of work. It ensures data integrity and manages concurrent access when multiple sessions interact with the database.

### 2.2 ACID Properties
| Property | Description |
| :--- | :--- |
| **Atomic** | Either all operations in the transaction succeed, or none of them take effect. |
| **Consistent** | Database constraints and invariants are preserved; the database moves from one valid state to another. |
| **Isolated** | Concurrent transactions do not interfere with each other's intermediate states. |
| **Durable** | Once committed, changes persist even in the event of a system crash or power loss. |

### 2.3 Transaction Control Statements
- `BEGIN;` / `BEGIN TRANSACTION;` — starts a new transaction.
- `COMMIT;` — makes all changes in the current transaction permanent.
- `ROLLBACK;` — undoes all changes made since the transaction began.
- `SAVEPOINT savepoint_name;` — creates an intermediate rollback point inside a transaction.
- `ROLLBACK TO savepoint_name;` — rolls back changes back to the specified savepoint while keeping earlier work in the transaction.
- `RELEASE SAVEPOINT savepoint_name;` — removes a previously defined savepoint.

### 2.4 Isolation Levels
| Level | Description | SQL Standard Phenomena Allowed | PostgreSQL Behavior |
| :--- | :--- | :--- | :--- |
| **SERIALIZABLE** | Highest isolation; concurrent execution is equivalent to a serial order. | None | Strict serializability; aborts conflicting transactions with serialization errors. |
| **REPEATABLE READ** | Re-reading rows returns consistent data within the transaction. | Phantom reads | Uses a transaction-level snapshot; prevents dirty, non-repeatable, and phantom reads. |
| **READ COMMITTED** | Sees only data committed before each statement starts. | Non-repeatable reads, Phantom reads | Default level; prevents dirty reads via statement-level snapshots. |
| **READ UNCOMMITTED** | Allows reading uncommitted changes from other transactions. | Dirty reads, Non-repeatable reads, Phantom reads | Mapped to `READ COMMITTED` (dirty reads do not occur in PostgreSQL). |

---

## 3. Practical Tasks

### 3.1 Setup: Create Test Database
```sql
DROP TABLE IF EXISTS accounts, products CASCADE;

CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    balance DECIMAL(10, 2) DEFAULT 0.00
);

CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    shop VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL
);

INSERT INTO accounts (name, balance) VALUES
('Alice', 1000.00),
('Bob', 500.00),
('Wally', 750.00);

INSERT INTO products (shop, product, price) VALUES
('Joe''s Shop', 'Coke', 2.50),
('Joe''s Shop', 'Pepsi', 3.00);
```

### 3.2 Task 1: Basic Transaction with COMMIT
```sql
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
COMMIT;
```

- **a) What are the balances of Alice and Bob after the transaction?**
  Alice's balance is **900.00** and Bob's balance is **600.00** (Wally remains **750.00**).
- **b) Why is it important to group these two UPDATE statements in a single transaction?**
  Grouping them guarantees **Atomicity** and **Consistency**. A transfer must either debit Alice and credit Bob together, or do neither—otherwise money could be lost or duplicated.
- **c) What would happen if the system crashed between the two UPDATE statements without a transaction?**
  In auto-commit mode, the first `UPDATE` would already be committed while the second never ran, leaving Alice with `900.00` and Bob with `500.00` ($100.00 missing from the system).

### 3.3 Task 2: Using ROLLBACK
```sql
BEGIN;
UPDATE accounts SET balance = balance - 500.00 WHERE name = 'Alice';
SELECT * FROM accounts WHERE name = 'Alice';
ROLLBACK;
SELECT * FROM accounts WHERE name = 'Alice';
```

- **a) What was Alice's balance after the UPDATE but before ROLLBACK?**
  Inside the open transaction, Alice's balance showed **400.00** (`900.00 - 500.00`).
- **b) What is Alice's balance after ROLLBACK?**
  After `ROLLBACK`, the uncommitted change was discarded and Alice's balance returned to **900.00**.
- **c) In what situations would you use ROLLBACK in a real application?**
  When an error occurs mid-workflow, business rules fail (e.g., insufficient balance or out-of-stock item), a constraint is violated, or a user cancels an operation before completion.

### 3.4 Task 3: Working with SAVEPOINTS
```sql
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
SAVEPOINT my_savepoint;
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
ROLLBACK TO my_savepoint;
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Wally';
COMMIT;
```

- **a) After COMMIT, what are the balances of Alice, Bob, and Wally?**
  Alice = **800.00**, Bob = **600.00**, Wally = **850.00**.
- **b) Was Bob's account ever credited? Why or why not in the final state?**
  Temporarily inside the transaction Bob's balance became `700.00`, but `ROLLBACK TO my_savepoint` reverted that statement before `COMMIT`. In the final committed state, Bob was not credited and stayed at **600.00**.
- **c) What is the advantage of using SAVEPOINT over starting a new transaction?**
  `SAVEPOINT` allows undoing only a specific part of a transaction without losing valid earlier steps (such as debiting Alice once) or committing partial changes prematurely.

### 3.5 Task 4: Isolation Level Demonstration
```sql
-- Terminal 1
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED; -- or SERIALIZABLE in Scenario B
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Wait for Terminal 2 to commit
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Terminal 2
BEGIN;
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
COMMIT;
```

- **a) In Scenario A, what data does Terminal 1 see before and after Terminal 2 commits?**
  Before Terminal 2 commits, Terminal 1 sees `Coke` (`2.50`) and `Pepsi` (`3.00`). After Terminal 2 commits, the second `SELECT` in Terminal 1 sees only `Fanta` (`3.50`).
- **b) In Scenario B, what data does Terminal 1 see?**
  In `SERIALIZABLE`, Terminal 1 sees its initial snapshot (`Coke` and `Pepsi`) across both `SELECT` queries until it finishes. Concurrent conflicting writes trigger a serialization error (`could not serialize access`).
- **c) Explain the difference in behavior between READ COMMITTED and SERIALIZABLE.**
  `READ COMMITTED` evaluates each statement against the latest committed data at that moment, whereas `SERIALIZABLE` isolates the entire transaction from concurrent changes and enforces serializable execution.

### 3.6 Task 5: Phantom Read Demonstration
```sql
-- Terminal 1
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
-- Wait for Terminal 2
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Terminal 2
BEGIN;
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Sprite', 4.00);
COMMIT;
```

- **a) Does Terminal 1 see the new product inserted by Terminal 2?**
  In PostgreSQL, **no**—both queries return the same `MAX` and `MIN` values because PostgreSQL uses snapshot isolation (`MVCC`) for `REPEATABLE READ`.
- **b) What is a phantom read?**
  A phantom read occurs when a transaction re-runs a query with a search/range condition and new rows inserted by another committed transaction appear in the result set.
- **c) Which isolation level prevents phantom reads?**
  According to the SQL standard, `SERIALIZABLE` prevents phantom reads (and in PostgreSQL, both `REPEATABLE READ` and `SERIALIZABLE` prevent them).

### 3.7 Task 6: Dirty Read Demonstration
```sql
-- Terminal 1
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Wait for Terminal 2 to UPDATE without COMMIT
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Wait for Terminal 2 to ROLLBACK
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Terminal 2
BEGIN;
UPDATE products SET price = 99.99 WHERE product = 'Fanta';
-- Wait, then:
ROLLBACK;
```

- **a) Did Terminal 1 see the price of 99.99? Why is this problematic?**
  In PostgreSQL, **no** (`READ UNCOMMITTED` behaves like `READ COMMITTED`). In systems that allow dirty reads, seeing `99.99` is problematic because decisions or calculations could be based on uncommitted data that gets rolled back.
- **b) What is a dirty read?**
  Reading uncommitted modifications made by another concurrent transaction.
- **c) Why should READ UNCOMMITTED be avoided in most applications?**
  Because reading unconfirmed data can lead to incorrect business logic, inaccurate reports, and broken consistency if the writer rolls back.

---

## 4. Independent Exercises

### Exercise 1: Transfer $200 from Bob to Wally with Balance Check
```sql
BEGIN;

DO $$
DECLARE
    v_balance DECIMAL(10, 2);
BEGIN
    SELECT balance INTO v_balance
    FROM accounts
    WHERE name = 'Bob'
    FOR UPDATE;

    IF v_balance IS NULL THEN
        RAISE EXCEPTION 'Account for Bob not found';
    ELSIF v_balance < 200.00 THEN
        RAISE EXCEPTION 'Insufficient funds for Bob: current balance is %', v_balance;
    END IF;

    UPDATE accounts SET balance = balance - 200.00 WHERE name = 'Bob';
    UPDATE accounts SET balance = balance + 200.00 WHERE name = 'Wally';
END $$;

COMMIT;
```

### Exercise 2: Multiple Savepoints
```sql
BEGIN;

INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Water', 1.50);
SAVEPOINT sp1;

UPDATE products SET price = 2.00 WHERE shop = 'Joe''s Shop' AND product = 'Water';
SAVEPOINT sp2;

DELETE FROM products WHERE shop = 'Joe''s Shop' AND product = 'Water';

ROLLBACK TO sp1;
COMMIT;
```
**Final state:** Rolling back to `sp1` undoes the `DELETE` and the price `UPDATE` (`2.00`), keeping the `INSERT` (`Water`, `1.50`) and committing it.

### Exercise 3: Concurrent Withdrawals from the Same Account
```sql
-- Session 1
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT balance FROM accounts WHERE name = 'Alice';
UPDATE accounts
SET balance = balance - 600.00
WHERE name = 'Alice' AND balance >= 600.00;
-- Hold open, then COMMIT;

-- Session 2
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT balance FROM accounts WHERE name = 'Alice';
UPDATE accounts
SET balance = balance - 600.00
WHERE name = 'Alice' AND balance >= 600.00;
-- Blocks until Session 1 commits; if Session 1 committed, fails with serialization error
COMMIT;
```
Under `READ COMMITTED`, Session 2 waits and then sees the updated balance (`WHERE balance >= 600.00` matches 0 rows, preventing overdraft). Under `REPEATABLE READ` / `SERIALIZABLE`, Session 2 encounters a concurrent update conflict and must be retried.

### Exercise 4: Fixing `MAX < MIN` Anomaly on `Sells(shop, product, price)`
Without transactions, if Sally runs `SELECT MAX(price)` before Joe deletes old rows and inserts a higher-priced item, and `SELECT MIN(price)` after Joe commits, Sally can observe `MAX < MIN`.
```sql
-- Joe's atomic update
BEGIN;
DELETE FROM Sells WHERE shop = 'Joe''s Shop';
INSERT INTO Sells VALUES ('Joe''s Shop', 'Fanta', 3.50);
COMMIT;

-- Sally's consistent reads
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price) FROM Sells WHERE shop = 'Joe''s Shop';
SELECT MIN(price) FROM Sells WHERE shop = 'Joe''s Shop';
COMMIT;
```

---

## 5. Questions for Self-Assessment

1. **ACID properties with examples:**
   - *Atomicity:* Transferring funds—both debit and credit succeed or neither does.
   - *Consistency:* `CHECK (balance >= 0)` prevents negative balances.
   - *Isolation:* Two users buying the last ticket at once do not double-book it.
   - *Durability:* A committed payment stays saved after a database crash.
2. **COMMIT vs. ROLLBACK:** `COMMIT` permanently saves changes from the transaction; `ROLLBACK` cancels all changes made in the transaction.
3. **SAVEPOINT vs. full ROLLBACK:** Use `SAVEPOINT` when you want to undo only part of a transaction (such as a failed step) while keeping earlier valid changes inside the same transaction.
4. **Four SQL isolation levels:** `READ UNCOMMITTED` (lowest isolation), `READ COMMITTED` (statement-level committed snapshots), `REPEATABLE READ` (snapshot/repeatable reads), and `SERIALIZABLE` (strictest isolation equivalent to serial execution).
5. **Dirty read:** Reading uncommitted data from another transaction; allowed by `READ UNCOMMITTED` in the SQL standard.
6. **Non-repeatable read:** Re-reading the same row in one transaction yields different values because another transaction updated and committed it in between.
7. **Phantom read:** Re-running a query with a filter condition returns new rows inserted by another committed transaction; prevented by `SERIALIZABLE` (and in PostgreSQL also by `REPEATABLE READ`).
8. **READ COMMITTED vs. SERIALIZABLE in high-traffic apps:** `READ COMMITTED` has lower lock/conflict overhead and fewer aborted transactions requiring retries, giving higher throughput when strict serializability is not needed.
9. **Maintaining consistency during concurrency:** Transactions use isolation levels, locking, and MVCC snapshots so concurrent reads and writes do not corrupt data or violate constraints.
10. **Uncommitted changes during a crash:** Uncommitted changes are discarded during crash recovery (e.g., via WAL rollback in PostgreSQL), restoring the database to the last consistent committed state.

---

## 6. Conclusion
In this laboratory work, we practiced managing SQL transactions using `BEGIN`, `COMMIT`, `ROLLBACK`, and `SAVEPOINT`, understood how ACID properties protect data integrity, and compared isolation levels (`READ UNCOMMITTED`, `READ COMMITTED`, `REPEATABLE READ`, `SERIALIZABLE`) under concurrent workloads.