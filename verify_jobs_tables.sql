SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
AND table_name IN (
  'interviews',
  'saved_jobs',
  'job_analytics',
  'application_status_log',
  'job_seeker_profiles'
)
ORDER BY table_name;
