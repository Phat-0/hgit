import 'dotenv/config';
import pg from 'pg';

const client = new pg.Client({
  connectionString: process.env.DATABASE_URL,
  connectionTimeoutMillis: 10000,
  ssl: { rejectUnauthorized: true }
});

try {
  await client.connect();

  const result = await client.query(
    'SELECT current_database() AS ten_database, current_user AS tai_khoan'
  );

  console.log('KET NOI THANH CONG');
  console.log(result.rows);
} catch (error) {
  console.error('KET NOI THAT BAI');
  console.error('Ma loi:', error.code);
  console.error('Thong bao:', error.message);
} finally {
  await client.end().catch(() => {});
}