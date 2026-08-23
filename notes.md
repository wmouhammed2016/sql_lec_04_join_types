* [ ] Explain the difference between joining tables - building wider tables - and appending tables - building taller tables.
* [ ] Explain why do we need to use JOINs in SQL.
* [ ] What are the JOIN types in SQL

1. We use the JOIN between tables because we need to build a more complete picture about a specific business entity such as the customer where the data about customers spreaded over multiple tables (reviews, orders, addresses, etc.) if we are going to build a complete picture about the customer then we need to JOIN the data from multiple tables on a specific customer.
2. We use the JOIN to enrich data i.e. if we have a customer table with missing ZIP code of the customer's country then we should JOIN the customer with the ZIP code reference table and start enriching the customer table with the ZIP code for his country.
3. We use JOINs for check the existance or the absence of a specific data e.g. if we need to check the customers who made orders or not. This will be through checking the existance of a specific customer in the orders table for example or the absense of a specific customer from the orders table.

So, these are the main three reasons for using the JOINs in SQL.

Now, we are going to learn about the different types of JOINs in SQL:

1. Basic JOINs
   1. No JOIN
   2. INNER JOIN
   3. LEFT JOIN
   4. RIGHT JOIN
   5. FULL OUTER JOIN
2. Advanced JOINs
   1. LEFT ANTI JOIN
   2. RIGHT ANTI JOIN
   3. FULL ANTI JOIN
   4. CROSS JOIN
