DROP POLICY IF EXISTS "att sessions read" ON public.attendance_sessions;
DROP POLICY IF EXISTS "att sessions lecturer write" ON public.attendance_sessions;

CREATE POLICY "att sessions read scoped"
ON public.attendance_sessions
FOR SELECT
TO authenticated
USING (
  public.has_role((select auth.uid()), 'admin')
  OR (
    public.has_role((select auth.uid()), 'lecturer')
    AND lecturer_id = (select auth.uid())
  )
  OR EXISTS (
    SELECT 1
    FROM public.enrollments e
    WHERE e.course_id = attendance_sessions.course_id
      AND e.student_id = (select auth.uid())
  )
);

CREATE POLICY "att sessions lecturer insert"
ON public.attendance_sessions
FOR INSERT
TO authenticated
WITH CHECK (
  lecturer_id = (select auth.uid())
  OR public.has_role((select auth.uid()), 'admin')
);

CREATE POLICY "att sessions lecturer update"
ON public.attendance_sessions
FOR UPDATE
TO authenticated
USING (
  lecturer_id = (select auth.uid())
  OR public.has_role((select auth.uid()), 'admin')
)
WITH CHECK (
  lecturer_id = (select auth.uid())
  OR public.has_role((select auth.uid()), 'admin')
);

CREATE POLICY "att sessions lecturer delete"
ON public.attendance_sessions
FOR DELETE
TO authenticated
USING (
  lecturer_id = (select auth.uid())
  OR public.has_role((select auth.uid()), 'admin')
);

DROP POLICY IF EXISTS "institutions read" ON public.institutions;

DROP POLICY IF EXISTS "assignment files read" ON storage.objects;
CREATE POLICY "assignment files read scoped"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'assignment-files'
  AND (
    EXISTS (
      SELECT 1
      FROM public.assignments a
      JOIN public.courses c ON c.id = a.course_id
      WHERE a.attachment_url = objects.name
        AND (
          public.has_role((select auth.uid()), 'admin')
          OR (
            public.has_role((select auth.uid()), 'lecturer')
            AND c.lecturer_id = (select auth.uid())
          )
          OR (
            a.status = 'published'
            AND EXISTS (
              SELECT 1
              FROM public.enrollments e
              WHERE e.course_id = a.course_id
                AND e.student_id = (select auth.uid())
            )
          )
        )
    )
    OR EXISTS (
      SELECT 1
      FROM public.submissions s
      JOIN public.assignments a ON a.id = s.assignment_id
      JOIN public.courses c ON c.id = a.course_id
      WHERE s.file_url = objects.name
        AND (
          s.student_id = (select auth.uid())
          OR public.has_role((select auth.uid()), 'admin')
          OR (
            public.has_role((select auth.uid()), 'lecturer')
            AND c.lecturer_id = (select auth.uid())
          )
        )
    )
  )
);