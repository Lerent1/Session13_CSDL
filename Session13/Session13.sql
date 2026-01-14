drop database if exists social_trigger_db;
create database social_trigger_db;
use social_trigger_db;

create table users (
    user_id int primary key auto_increment,
    username varchar(50) unique not null,
    email varchar(100) unique not null,
    created_at date,
    follower_count int default 0,
    post_count int default 0
);

create table posts (
    post_id int primary key auto_increment,
    user_id int,
    content text,
    created_at datetime,
    like_count int default 0,
    foreign key (user_id) references users(user_id)
        on delete cascade
);

create table likes (
    like_id int primary key auto_increment,
    user_id int,
    post_id int,
    liked_at datetime default current_timestamp,
    foreign key (user_id) references users(user_id)
        on delete cascade,
    foreign key (post_id) references posts(post_id)
        on delete cascade
);

create table friendships (
    follower_id int,
    followee_id int,
    status enum('pending', 'accepted') default 'accepted',
    primary key (follower_id, followee_id),
    foreign key (follower_id) references users(user_id) on delete cascade,
    foreign key (followee_id) references users(user_id) on delete cascade
);

INSERT INTO users (username, email, created_at) VALUES
('alice', 'alice@example.com', '2025-01-01'),
('bob', 'bob@example.com', '2025-01-02'),
('charlie', 'charlie@example.com', '2025-01-03');

INSERT INTO posts (user_id, content, created_at) VALUES
(1, 'Hello world from Alice!', '2025-01-10 10:00:00'),
(1, 'Second post by Alice', '2025-01-10 12:00:00'),
(2, 'Bob first post', '2025-01-11 09:00:00'),
(3, 'Charlie sharing thoughts', '2025-01-12 15:00:00');
SELECT * FROM users;

INSERT INTO likes (user_id, post_id, liked_at) VALUES
(2, 1, '2025-01-10 11:00:00'),
(3, 1, '2025-01-10 13:00:00'),
(1, 3, '2025-01-11 10:00:00'),
(3, 4, '2025-01-12 16:00:00');

-- bai 1:
delimiter //
create trigger trg_after_insert_post
after insert on posts
for each row
begin
    update users
    set post_count = post_count + 1
    where user_id = new.user_id;
end//

create trigger trg_after_delete_post
after delete on posts
for each row
begin
    update users
    set post_count = post_count - 1
    where user_id = old.user_id;
end//
delimiter ;

select * from users;

delete from posts where post_id = 2;
select * from users;

-- bai 2:
delimiter //
create trigger trg_after_insert_like
after insert on likes
for each row
begin
    update posts
    set like_count = like_count + 1
    where post_id = new.post_id;
end//

create trigger trg_after_delete_like
after delete on likes
for each row
begin
    update posts
    set like_count = like_count - 1
    where post_id = old.post_id;
end//
delimiter ;

INSERT INTO likes (user_id, post_id, liked_at) VALUES (2, 4, NOW());
SELECT * FROM posts WHERE post_id = 4;
SELECT * FROM user_statistics;

-- bai 3:
delimiter //
create trigger trg_before_insert_like
before insert on likes
for each row
begin
    declare post_owner int;

    select user_id
    into post_owner
    from posts
    where post_id = new.post_id;

    if post_owner is null then
        signal sqlstate '45000'
        set message_text = 'post khong ton tai';
    end if;

    if new.user_id = post_owner then
        signal sqlstate '45000'
        set message_text = 'khong duoc like bai viet cua chinh minh';
    end if;
end//

create trigger trg_after_update_like
after update on likes
for each row
begin
    if old.post_id <> new.post_id then
        update posts set like_count = like_count - 1
        where post_id = old.post_id;

        update posts set like_count = like_count + 1
        where post_id = new.post_id;
    end if;
end//
delimiter ;

INSERT INTO likes (user_id, post_id)
VALUES (2, 4);

SELECT * FROM posts WHERE post_id = 4;

UPDATE likes
SET post_id = 3
WHERE like_id = 2;

SELECT * FROM posts WHERE post_id IN (3,4);
DELETE FROM likes WHERE like_id = 2;
SELECT * FROM posts;
SELECT * FROM user_statistics;

-- bai 4:
create table post_history (
    history_id int primary key auto_increment,
    post_id int,
    old_content text,
    new_content text,
    changed_at datetime,
    changed_by_user_id int,
    foreign key (post_id) references posts(post_id)
        on delete cascade
);

delimiter //
create trigger trg_before_update_post
before update on posts
for each row
begin
    if old.content <> new.content then
        insert into post_history (
            post_id,
            old_content,
            new_content,
            changed_at,
            changed_by_user_id
        )
        values (
            old.post_id,
            old.content,
            new.content,
            now(),
            old.user_id
        );
    end if;
end//
delimiter ;

UPDATE posts
SET content = 'Alice updated her first post!'
WHERE post_id = 1;

UPDATE posts
SET content = 'Bob updated his first post!'
WHERE post_id = 3;

SELECT * FROM post_history;

SELECT post_id, content, like_count
FROM posts;

-- bai 5:
drop procedure if exists add_user;
delimiter //
create procedure add_user(
    in p_username varchar(50),
    in p_email varchar(100),
    in p_created_at date
)
begin
    insert into users (username, email, created_at)
    values (p_username, p_email, p_created_at);
end//
delimiter ;

delimiter //
create trigger trg_before_insert_user
before insert on users
for each row
begin
    if new.email not like '%@%.%' then
        signal sqlstate '45000'
        set message_text = 'email khong hop le';
    end if;

    if new.username not regexp '^[a-zA-Z0-9_]+$' then
        signal sqlstate '45000'
        set message_text = 'username khong hop le';
    end if;
end//
delimiter ;

call add_user('david_01', 'david01@example.com', '2025-01-05');
call add_user('emma', 'emmaexample.com', '2025-01-06');
call add_user('john@123', 'john123@example.com', '2025-01-07');

SELECT * FROM users;

-- bai 6:
delimiter //
create trigger trg_after_insert_friendship
after insert on friendships
for each row
begin
    if new.status = 'accepted' then
        update users
        set follower_count = follower_count + 1
        where user_id = new.followee_id;
    end if;
end//

create trigger trg_after_delete_friendship
after delete on friendships
for each row
begin
    if old.status = 'accepted' then
        update users
        set follower_count = follower_count - 1
        where user_id = old.followee_id;
    end if;
end//
delimiter ;

drop procedure if exists follow_user;
delimiter //
create procedure follow_user(
    in p_follower_id int,
    in p_followee_id int,
    in p_status varchar(10)
)
begin
    if p_follower_id = p_followee_id then
        signal sqlstate '45000'
        set message_text = 'khong the tu follow chinh minh';
    end if;

    if exists (
        select 1 from friendships
        where follower_id = p_follower_id
          and followee_id = p_followee_id
    ) then
        signal sqlstate '45000'
        set message_text = 'da ton tai follow';
    end if;

    insert into friendships (follower_id, followee_id, status)
    values (p_follower_id, p_followee_id, p_status);
end//
delimiter ;

create or replace view user_statistics as
select
    u.user_id,
    u.username,
    count(p.post_id) as post_count,
    ifnull(sum(p.like_count), 0) as total_likes
from users u
left join posts p on u.user_id = p.user_id
group by u.user_id, u.username;

create or replace view user_profile as
select
    u.user_id,
    u.username,
    u.follower_count,
    count(p.post_id) as post_count,
    ifnull(sum(p.like_count), 0) as total_likes,
    group_concat(p.content order by p.created_at desc separator ' | ') as recent_posts
from users u
left join posts p on u.user_id = p.user_id
group by u.user_id, u.username, u.follower_count;

CALL follow_user(2, 1, 'accepted');
CALL follow_user(2, 1, 'accepted');

SELECT user_id, username, follower_count FROM users;

SELECT * FROM user_profile;

DELETE FROM friendships
WHERE follower_id = 2 AND followee_id = 1;

SELECT user_id, username, follower_count FROM users;
SELECT * FROM user_profile;