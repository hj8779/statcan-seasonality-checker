# statcan-seasonality-checker
Analyser for timeseries vectors on StatCan


# Install
```bash
npm install

```

# Supabase Transaction Pooler (.env example)
```

DATABASE_URL=postgresql://postgres.[ref]:[password]@aws-0-[region].pooler.supabase.com:6543/postgres
DB_POOL_SIZE=10
```

# Access rules

Anyone can read the data; only registered admin accounts can write (`supabase/admin_rls.sql`).
Sign in at `/admin/` on the dashboard to save analyses. The scanner connects with `DATABASE_URL`
and is not affected. After `drizzle-kit push`, run the SQL file again.
