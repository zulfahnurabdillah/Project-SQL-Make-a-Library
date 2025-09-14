use library_project
ALTER TABLE books
ADD CONSTRAINT PK_books PRIMARY KEY (isbn);

alter table employees
add constraint fk_branch_id FOREIGN KEY (branch_id) REFERENCES branch(branch_id)

alter table issued_status
add constraint fk_issued_member_id FOREIGN KEY (issued_member_id) REFERENCES members(member_id)
alter table issued_status
add constraint fk_issued_emp_id FOREIGN KEY (issued_emp_id) REFERENCES employees(emp_id)
alter table issued_status
add constraint fk_issued_book_isbn FOREIGN KEY (issued_book_isbn) REFERENCES books(isbn)
alter table return_status
add constraint fk_issued_status FOREIGN KEY (issued_id) REFERENCES issued_status(issued_id)

select * from issued_status
select * from return_status

SELECT r.issued_id
FROM return_status r
LEFT JOIN issued_status i 
       ON r.issued_id = i.issued_id
WHERE i.issued_id IS NULL;

DELETE FROM return_status
WHERE issued_id NOT IN (SELECT issued_id FROM issued_status);

EXEC sp_rename 'books.status', 'status_1', 'COLUMN';

ALTER TABLE return_status
ADD book_quality VARCHAR(15) DEFAULT('Good')
WHERE book_quality IS NULL;

UPDATE return_status
SET book_quality = 'Damaged'
WHERE issued_id
	IN('IS112', 'IS117', 'IS118')
SELECT * FROM return_status

-- Tambah kolom baru dengan tipe yang benar
ALTER TABLE books
ADD rental_price_int INT;

-- Update isi kolom baru (ambil jam sebagai angka harga, misalnya jam=03 jadi 3)
UPDATE books
SET rental_price_int = DATEPART(HOUR, rental_price);

-- Hapus kolom lama
ALTER TABLE books
DROP COLUMN rental_price;

-- Rename kolom baru jadi rental_price
EXEC sp_rename 'books.rental_price_int', 'rental_price', 'COLUMN';

select * from books
select * from employees
select * from branch
select * from members
select * from issued_status
select * from return_status

--Task 1. Create a New Book Record -- "978-1-60129-456-2', 'To Kill a Mockingbird', 'Classic', 6.00, 'yes', 'Harper Lee', 'J.B. Lippincott & Co.')"
INSERT INTO books(isbn, book_title, category, status_1, author, publisher, rental_price)
VALUES('978-1-60129-456-2', 'To Kill a Mockingbird', 'Classic', 1, 'Harper Lee', 'J.B. Lippincott & Co.', 6.00);
SELECT * FROM books;

--Task 2: Update an Existing Member's Address
select * from members
UPDATE members
SET member_address = '125 Oak St'
WHERE member_id = 'C103';

--Task 3: Delete a Record from the Issued Status Table -- Objective: Delete the record with issued_id = 'IS121' from the issued_status table.
select * from issued_status
DELETE FROM issued_status
WHERE   issued_id =   'IS121';

--Task 4: Retrieve All Books Issued by a Specific Employee -- Objective: Select all books issued by the employee with emp_id = 'E101'.
select * from issued_status
select * from issued_status
where issued_emp_id = 'E101';

--Task 5: List Members Who Have Issued More Than One Book -- Objective: Use GROUP BY to find members who have issued more than one book.
select * from issued_status
SELECT
    issued_emp_id,
    COUNT(*) as books
FROM issued_status
GROUP BY issued_emp_id
HAVING COUNT(*) > 1

--Task 6: Create Summary Tables: Used CTAS to generate new tables based on query results - each book and total book_issued_cnt
select * from books as b
join issued_status as ist
on ist.issued_book_isbn = b.isbn

CREATE TABLE book_issued_cnt (
    isbn VARCHAR(50),
    book_title VARCHAR(255),
    issue_count INT
);

INSERT INTO book_issued_cnt (isbn, book_title, issue_count)
SELECT b.isbn, b.book_title, COUNT(ist.issued_id) AS issue_count
FROM issued_status as ist
JOIN books as b
    ON ist.issued_book_isbn = b.isbn
GROUP BY b.isbn, b.book_title;

SELECT * FROM book_issued_cnt

--Task 7. Retrieve All Books in a Specific Category:
SELECT * FROM books
WHERE category = 'Classic';

--Task 8: Find Total Rental Income by Category:
select * from books as b
join issued_status as ist
on ist.issued_book_isbn = b.isbn
SELECT 
    b.category,
    SUM(b.rental_price),
    COUNT(*)
FROM 
issued_status as ist
JOIN
books as b
ON b.isbn = ist.issued_book_isbn
GROUP BY b.category

--List Members Who Registered in the Last 180 Days:
SELECT *FROM members
WHERE reg_date >= DATEADD(year, -3, GETDATE());

--List Employees with Their Branch Manager's Name and their branch details:
select * from branch
select * from employees
SELECT * FROM employees AS e1
join branch as b
on b.branch_id = e1.branch_id
SELECT 
    e1.emp_id,
    e1.emp_name,
    e1.position,
    e1.salary,
    b.*,
    e2.emp_name as manager
FROM employees as e1
JOIN 
branch as b
ON e1.branch_id = b.branch_id    
JOIN
employees as e2
ON e2.emp_id = b.manager_id

--Task 11. Create a Table of Books with Rental Price Above a Certain Threshold:
SELECT *
INTO expensive_books
FROM books
WHERE rental_price > 7.00;
 
--Task 12: Retrieve the List of Books Not Yet Returned SELECT * FROM expensive_books
SELECT * FROM issued_status
SELECT * FROM issued_status as ist
LEFT JOIN
return_status as rs
ON rs.issued_id = ist.issued_id
WHERE rs.return_id IS NULL;

--Task 13: Identify Members with Overdue Books
SELECT 
    ist.issued_member_id,
    m.member_name,
    bk.book_title,
    ist.issued_date,
    -- rs.return_date,
    DATEDIFF(DAY, ist.issued_date, GETDATE()) AS over_dues_days
FROM issued_status AS ist
JOIN members AS m
    ON m.member_id = ist.issued_member_id
JOIN books AS bk
    ON bk.isbn = ist.issued_book_isbn
LEFT JOIN return_status AS rs
    ON rs.issued_id = ist.issued_id
WHERE 
    rs.return_date IS NULL
    AND DATEDIFF(DAY, ist.issued_date, GETDATE()) > 30
ORDER BY ist.issued_member_id;

--Task 14: Update Book Status on Return
SELECT * FROM issued_status
WHERE issued_book_isbn = '978-0-451-52994-2'

SELECT * FROM books 
WHERE isbn = '978-0-451-52994-2'

UPDATE books 
SET status_1 = '0'
WHERE isbn = '978-0-451-52994-2'

SELECT * FROM return_status
WHERE issued_id = 'IS130';

INSERT INTO return_status(return_id, issued_id, return_date, book_quality, return_book_name, return_book_isbn)
VALUES('RS125', 'IS130', getdate(), 'Good', 'unknown', 'unknown')
SELECT * FROM return_status 
WHERE issued_id = 'IS130'
----------------------------------------------------------

CREATE OR ALTER PROCEDURE add_return_records
    @p_return_id VARCHAR(10),
    @p_issued_id VARCHAR(10),
    @p_book_quality VARCHAR(10)
AS
BEGIN
    DECLARE @v_isbn VARCHAR(50);
    DECLARE @v_book_name VARCHAR(80);

    -- 1. Insert ke tabel return_status
    INSERT INTO return_status(return_id, issued_id, return_date, book_quality)
    VALUES (@p_return_id, @p_issued_id, CAST(GETDATE() AS DATE), @p_book_quality);

    -- 2. Ambil ISBN & nama buku dari issued_status
    SELECT 
        @v_isbn = issued_book_isbn,
        @v_book_name = issued_book_name
    FROM issued_status
    WHERE issued_id = @p_issued_id;

    -- 3. Update status buku jadi tersedia
    UPDATE books
    SET status_1 = 'yes'
    WHERE isbn = @v_isbn;

    -- 4. Notifikasi ke user
    PRINT 'Thank you for returning the book: ' + @v_book_name;
END;
GO
EXEC add_return_records 'RS138', 'IS135', 'Good';
EXEC add_return_records 'RS148', 'IS140', 'Good';

select * from return_status

--Task 15: Branch Performance Report
SELECT 
    b.branch_id,
    b.manager_id,
    COUNT(ist.issued_id) as number_book_issued,
    COUNT(rs.return_id) as number_of_book_return,
    SUM(bk.rental_price) as total_revenue
INTO branch_reports
FROM issued_status as ist
JOIN employees as e
    ON e.emp_id = ist.issued_emp_id
JOIN branch as b
    ON e.branch_id = b.branch_id
LEFT JOIN return_status as rs
    ON rs.issued_id = ist.issued_id
JOIN books as bk
    ON ist.issued_book_isbn = bk.isbn
GROUP BY b.branch_id, b.manager_id;

SELECT * FROM branch_reports;

--Task 16: CTAS: Create a Table of Active Members
SELECT *
INTO active_members
FROM members
WHERE member_id IN (
    SELECT DISTINCT issued_member_id
    FROM issued_status
    WHERE issued_date >= DATEADD(YEAR, -3, GETDATE())
);

SELECT * FROM active_members;

--Task 17: Find Employees with the Most Book Issues Processed
SELECT * FROM issued_status AS ist
JOIN
employees AS e
ON e.emp_id = ist.issued_emp_id
JOIN branch as b
ON e.branch_id = b.branch_id

SELECT 
    e.emp_name,
    b.*,
    COUNT(ist.issued_id) as no_book_issued
FROM issued_status as ist
JOIN
employees as e
ON e.emp_id = ist.issued_emp_id
JOIN
branch as b
ON e.branch_id = b.branch_id
GROUP BY e.emp_name, b.branch_id, b.manager_id, b.branch_address, b.contact_no;

----Task 18: Stored Procedure Objective
CREATE OR ALTER PROCEDURE issue_book
    @p_issued_id VARCHAR(10),
    @p_issued_member_id VARCHAR(30),
    @p_issued_book_isbn VARCHAR(30),
    @p_issued_emp_id VARCHAR(10)
AS
BEGIN
    DECLARE @v_status VARCHAR(10);

    -- 1. Cek status buku
    SELECT @v_status = status_1   -- pastikan nama kolomnya sama dengan di tabelmu
    FROM books
    WHERE isbn = @p_issued_book_isbn;

    -- 2. Jika status buku "yes"
    IF @v_status = 'yes'
    BEGIN
        -- Insert ke issued_status
        INSERT INTO issued_status(issued_id, issued_member_id, issued_date, issued_book_isbn, issued_emp_id)
        VALUES (@p_issued_id, @p_issued_member_id, CAST(GETDATE() AS DATE), @p_issued_book_isbn, @p_issued_emp_id);

        -- Update status buku jadi "no"
        UPDATE books
        SET status_1 = 'no'
        WHERE isbn = @p_issued_book_isbn;

        PRINT 'Book records added successfully for book isbn: ' + @p_issued_book_isbn;
    END
    ELSE
    BEGIN
        PRINT 'Sorry, the book you requested is unavailable. ISBN: ' + @p_issued_book_isbn;
    END
END;
GO

select * from books
select * from issued_status
EXEC issue_book 'IS155', 'C108', '978-0-553-29698-2', 'E104';
EXEC issue_book 'IS156', 'C108', '978-0-375-41398-8', 'E104';
SELECT * FROM books WHERE isbn = '978-0-375-41398-8';





