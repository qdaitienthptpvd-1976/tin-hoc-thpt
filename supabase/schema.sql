-- Chạy toàn bộ script này trong Supabase Dashboard > SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '',
 role text not null default 'student' check (role in ('student','teacher','admin')),
 created_at timestamptz not null default now()
);
create table if not exists public.classes (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 grade int not null check (grade between 10 and 12),
 teacher_id uuid not null references public.profiles(id) on delete cascade,
 join_code text not null unique,
 created_at timestamptz not null default now()
);
create table if not exists public.enrollments (
 id uuid primary key default gen_random_uuid(),
 class_id uuid not null references public.classes(id) on delete cascade,
 student_id uuid not null references public.profiles(id) on delete cascade,
 created_at timestamptz not null default now(),
 unique(class_id,student_id)
);
create table if not exists public.assignments (
 id uuid primary key default gen_random_uuid(),
 class_id uuid not null references public.classes(id) on delete cascade,
 title text not null,
 description text not null default '',
 due_at timestamptz,
 created_by uuid not null references public.profiles(id),
 created_at timestamptz not null default now()
);
create table if not exists public.quizzes (
 id uuid primary key default gen_random_uuid(),
 assignment_id uuid not null references public.assignments(id) on delete cascade,
 questions jsonb not null default '[]'::jsonb,
 created_at timestamptz not null default now()
);
create table if not exists public.submissions (
 id uuid primary key default gen_random_uuid(),
 assignment_id uuid not null references public.assignments(id) on delete cascade,
 student_id uuid not null references public.profiles(id) on delete cascade,
 answers jsonb not null default '{}'::jsonb,
 score numeric(5,2),
 submitted_at timestamptz not null default now(),
 unique(assignment_id,student_id)
);
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,full_name,role)
 values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''),'student')
 on conflict(id) do nothing;
 return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
create or replace function public.is_teacher() returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.profiles where id=auth.uid() and role in ('teacher','admin'));
$$;
create or replace function public.is_enrolled(target_class uuid) returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.enrollments where class_id=target_class and student_id=auth.uid());
$$;
alter table public.profiles enable row level security;
alter table public.classes enable row level security;
alter table public.enrollments enable row level security;
alter table public.assignments enable row level security;
alter table public.quizzes enable row level security;
alter table public.submissions enable row level security;
create policy "read own profile" on public.profiles for select to authenticated using(id=auth.uid() or public.is_teacher());
create policy "update own profile" on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid() and role='student');
create policy "teacher creates classes" on public.classes for insert to authenticated with check(teacher_id=auth.uid() and public.is_teacher());
create policy "teacher reads own classes; students read enrolled" on public.classes for select to authenticated using(teacher_id=auth.uid() or public.is_enrolled(id));
create policy "teacher updates own classes" on public.classes for update to authenticated using(teacher_id=auth.uid() and public.is_teacher()) with check(teacher_id=auth.uid() and public.is_teacher());
drop policy if exists "student enrolls self" on public.enrollments;
create policy "read enrollments" on public.enrollments for select to authenticated using(student_id=auth.uid() or exists(select 1 from public.classes c where c.id=class_id and c.teacher_id=auth.uid()));
create policy "teacher manages assignments" on public.assignments for all to authenticated using(exists(select 1 from public.classes c where c.id=class_id and c.teacher_id=auth.uid() and public.is_teacher())) with check(exists(select 1 from public.classes c where c.id=class_id and c.teacher_id=auth.uid() and public.is_teacher()));
create policy "students read class assignments" on public.assignments for select to authenticated using(public.is_enrolled(class_id));
create policy "read quizzes for enrolled classes" on public.quizzes for select to authenticated using(exists(select 1 from public.assignments a where a.id=assignment_id and (public.is_enrolled(a.class_id) or exists(select 1 from public.classes c where c.id=a.class_id and c.teacher_id=auth.uid()))));
create policy "teacher manages quizzes" on public.quizzes for all to authenticated using(exists(select 1 from public.assignments a join public.classes c on c.id=a.class_id where a.id=assignment_id and c.teacher_id=auth.uid() and public.is_teacher())) with check(exists(select 1 from public.assignments a join public.classes c on c.id=a.class_id where a.id=assignment_id and c.teacher_id=auth.uid() and public.is_teacher()));
create policy "student submits own work" on public.submissions for insert to authenticated with check(student_id=auth.uid() and exists(select 1 from public.assignments a where a.id=assignment_id and public.is_enrolled(a.class_id)));
create policy "student reads own submissions; teacher reads class submissions" on public.submissions for select to authenticated using(student_id=auth.uid() or exists(select 1 from public.assignments a join public.classes c on c.id=a.class_id where a.id=assignment_id and c.teacher_id=auth.uid()));
create policy "student updates own submission" on public.submissions for update to authenticated using(student_id=auth.uid()) with check(student_id=auth.uid());
-- Cấp quyền giáo viên sau khi người đó đăng ký tài khoản:
-- update public.profiles set role='teacher' where id=(select id from auth.users where email='EMAIL_GIAO_VIEN');

-- Tham gia lớp an toàn: mã lớp được kiểm tra tại máy chủ, không thể bỏ qua từ trình duyệt.
create or replace function public.join_class_by_code(code_input text)
returns uuid language plpgsql security definer set search_path=public as $$
declare target_id uuid;
begin
 if auth.uid() is null then raise exception 'Bạn cần đăng nhập.'; end if;
 select id into target_id from public.classes where upper(join_code)=upper(trim(code_input));
 if target_id is null then raise exception 'Mã lớp không hợp lệ.'; end if;
 insert into public.enrollments(class_id,student_id) values(target_id,auth.uid())
 on conflict(class_id,student_id) do nothing;
 return target_id;
end; $$;
revoke all on function public.join_class_by_code(text) from public;
grant execute on function public.join_class_by_code(text) to authenticated;

-- Quiz answers are never exposed to student browser clients.
drop policy if exists "read quizzes for enrolled classes" on public.quizzes;
create or replace function public.get_student_quiz(assignment_input uuid)
returns table(assignment_id uuid, questions jsonb)
language plpgsql security definer set search_path=public as $$
declare q jsonb; class_target uuid;
begin
 if auth.uid() is null then raise exception 'Bạn cần đăng nhập.'; end if;
 select a.class_id into class_target from public.assignments a where a.id=assignment_input;
 if class_target is null or not public.is_enrolled(class_target) then raise exception 'Bạn không thuộc lớp được giao bài.'; end if;
 select coalesce(jsonb_agg(item.value - 'answer' order by item.ordinality),'[]'::jsonb)
 into q from public.quizzes z cross join lateral jsonb_array_elements(z.questions) with ordinality item(value,ordinality)
 where z.assignment_id=assignment_input;
 return query select assignment_input,coalesce(q,'[]'::jsonb);
end; $$;
create or replace function public.submit_student_quiz(assignment_input uuid, answers_input jsonb)
returns numeric language plpgsql security definer set search_path=public as $$
declare q jsonb; class_target uuid; total int; correct int; i int; answer_val int; given_val int; result numeric(5,2);
begin
 if auth.uid() is null then raise exception 'Bạn cần đăng nhập.'; end if;
 select a.class_id into class_target from public.assignments a where a.id=assignment_input;
 if class_target is null or not public.is_enrolled(class_target) then raise exception 'Bạn không thuộc lớp được giao bài.'; end if;
 select z.questions into q from public.quizzes z where z.assignment_id=assignment_input limit 1;
 if q is null or jsonb_typeof(answers_input)<>'array' then raise exception 'Bài kiểm tra hoặc câu trả lời không hợp lệ.'; end if;
 total:=jsonb_array_length(q);
 if jsonb_array_length(answers_input)<>total then raise exception 'Số câu trả lời không khớp.'; end if;
 correct:=0;
 for i in 0..total-1 loop
  answer_val:=(q->i->>'answer')::int;
  given_val:=case when jsonb_typeof(answers_input->i)='number' then (answers_input->>i)::int else -1 end;
  if given_val=answer_val then correct:=correct+1; end if;
 end loop;
 result:=round((correct::numeric*10)/greatest(total,1),2);
 insert into public.submissions(assignment_id,student_id,answers,score)
 values(assignment_input,auth.uid(),answers_input,result)
 on conflict(assignment_id,student_id) do update set answers=excluded.answers,score=excluded.score,submitted_at=now();
 return result;
end; $$;
revoke all on function public.get_student_quiz(uuid) from public;
revoke all on function public.submit_student_quiz(uuid,jsonb) from public;
grant execute on function public.get_student_quiz(uuid) to authenticated;
grant execute on function public.submit_student_quiz(uuid,jsonb) to authenticated;
-- Giáo viên xem tên học sinh đã nộp: bổ sung quyền đọc hồ sơ có điều kiện.
drop policy if exists "read own profile" on public.profiles;
create policy "read profiles for self or own class teachers" on public.profiles for select to authenticated using (
 id=auth.uid() or exists (
  select 1 from public.enrollments e join public.classes c on c.id=e.class_id
  where e.student_id=profiles.id and c.teacher_id=auth.uid()
 )
);

-- Chỉ RPC submit_student_quiz được phép ghi bài nộp và điểm; học sinh không thể tự sửa điểm qua API.
drop policy if exists "student submits own work" on public.submissions;
drop policy if exists "student updates own submission" on public.submissions;
