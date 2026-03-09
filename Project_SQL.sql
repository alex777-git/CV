
/*1. Получите количество проектов, подписанных в 2023 году.
В результат вывести одно значение количества.*/

select count(p.project_id )
from project p 
where date_part( 'year', p.sign_date)= '2023'


/*2. Получите общий возраст сотрудников, нанятых в 2022 году.
Результат вывести одним значением в виде "... years ... month ... days"
Использование более 2х функций для работы с типом данных дата и время будет являться ошибкой.*/

select  sum(age(current_date, p.birthdate)) 
from employee e 
join person p on p.person_id = e.person_id 
where date_part( 'year', e.hire_date )= '2022'

/*3. Получите сотрудников, у которого фамилия начинается на М, всего в фамилии 8 букв и который работает дольше других.
Если таких сотрудников несколько, выведите одного случайного.
В результат выведите два столбца, в первом должны быть имя и фамилия через пробел, во втором дата найма.*/

select p.first_name ||' '|| p.last_name, e.hire_date 
from employee e 
join person p on e.person_id = p.person_id
where p.last_name like 'М%' and length(p.last_name ) = 8
order by e.hire_date 
limit 1

/*4. Получите среднее значение полных лет сотрудников, которые уволены и не задействованы на проектах.
В результат вывести одно среднее значение. Если получаете null, то в результат нужно вывести 0.*/

select case 
	when date_part('year', avg(age(p.birthdate))) is not null
		then date_part('year', avg(age(p.birthdate)))
	when date_part('year', avg(age(p.birthdate))) is null
		then 0
end as avg_age
from employee e
join person p on e.person_id = p.person_id
join project pr on e.employee_id  =  any(pr.employees_id)
where e.dismissal_date is not null and pr.project_id is null 




/* 5. Чему равна сумма полученных платежей от контрагентов из Жуковский, Россия.
В результат вывести одно значение суммы.*/

select sum(pp.amount )
from country c 
join city c2  on c.country_id =c2.country_id 
join address a  on c2.city_id  = a.city_id 
join customer cus on a.address_id = cus.address_id 
join project p on cus.customer_id  =p.customer_id 
join project_payment pp  on p.project_id  = pp.project_id 
where c.country_name  = 'Россия' and c2.city_name = 'Жуковский' and pp.fact_transaction_timestamp is not null

/* 6. Пусть руководитель проекта получает премию в 1% от стоимости завершенных проектов.
Если взять завершенные проекты, какой руководитель проекта получит самый большой бонус?
В результат нужно вывести идентификатор руководителя проекта, его ФИО и размер бонуса.
Если таких руководителей несколько, предусмотреть вывод всех.*/

select * from(select rank() over ( order by sum(p.project_cost*0.01) desc ),
p.project_manager_id, per.last_name ||' '|| per.first_name ||' '|| per.middle_name as ФИО , sum(p.project_cost*0.01 )
from project p 
join employee e on e.employee_id = p.project_manager_id 
join person per on per.person_id = e.person_id 
where p.status = 'Завершен'
group by p.project_manager_id, per.last_name ||' '|| per.first_name ||' '|| per.middle_name
order by sum(p.project_cost*0.01) desc)
where rank = 1



/*7. Получите накопительный итог планируемых авансовых платежей на каждый месяц в отдельности.
Выведите в результат те даты планируемых платежей, которые идут после преодаления накопительной суммой значения в 30 000 000*/


with cte1 as(
select   plan_payment_date,  sum(pp.amount) over (partition by date_trunc('month', plan_payment_date) order by plan_payment_date ) 
from project_payment pp 
where pp.payment_type = 'Авансовый'
 ),
 cte2 as (select dense_rank() over (partition by   date_trunc('month', plan_payment_date) order by plan_payment_date ), *
from cte1
where sum > 30000000
order by plan_payment_date )
select distinct plan_payment_date, sum 
from cte2
where dense_rank = 1




/*8. Используя рекурсию посчитайте сумму фактических окладов сотрудников из структурного подразделения с id равным 17 и всех дочерних подразделений.
В результат вывести одно значение суммы.*/

with recursive r as(
select cs.unit_id , cs.parent_id 
from company_structure cs 
where cs.unit_id = 17 
union   
select cs.unit_id, cs.parent_id 
from r
join company_structure cs  on cs.parent_id  = r.unit_id )
select sum(em.salary *em.rate  ) 
from r
join "position" p  on r.unit_id = p.unit_id 
join employee_position  em on p.position_id  = em.position_id 

/*9. Задание выполняется одним запросом.
Сделайте сквозную нумерацию фактических платежей по проектам на каждый год в отдельности в порядке даты платежей.
Получите платежи, сквозной номер которых кратен 5.
Выведите скользящее среднее размеров платежей с шагом 2 строки назад и 2 строки вперед от текущей.
Получите сумму скользящих средних значений.
Получите сумму стоимости проектов на каждый год.
Выведите в результат значение года (годов) и сумму проектов, где сумма проектов меньше, чем сумма скользящих средних значений.*/
 
 with cte1 as(  
select pp.project_payment_id, pp.amount, pp.fact_transaction_timestamp, row_number() over (partition by  date_trunc( 'year', pp.fact_transaction_timestamp) order by pp.fact_transaction_timestamp)
from project_payment pp 
where pp.fact_transaction_timestamp  is not null),
cte2 as(
select "row_number",amount, fact_transaction_timestamp , avg(amount )  over (order by fact_transaction_timestamp ROWS BETWEEN 2 PRECEDING AND 2 following) as  w1  
from cte1 
where row_number %5 = 0 ),
cte3 as (
select sum(w1) as sum_mean
from cte2),
cte4 as (select date_part('year',fact_transaction_timestamp), sum(amount) as sum_on_year
 from cte1 
 group by date_part('year',fact_transaction_timestamp))
 select date_part, sum_on_year  
 from cte3
 cross join cte4
 where sum_on_year < sum_mean
 
 
 



 







