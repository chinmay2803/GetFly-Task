const request = require('supertest');
const jwt = require('jsonwebtoken');
const createApp = require('../src/app');
const { setupTestDB, clearTestDB, teardownTestDB } = require('./setup');

const app = createApp();

beforeAll(async () => {
  await setupTestDB();
});

afterEach(async () => {
  await clearTestDB();
});

afterAll(async () => {
  await teardownTestDB();
});

describe('Authentication API', () => {
  const validUser = {
    name: 'Alice Johnson',
    email: '  Alice.Johnson@Example.COM ',
    password: 'StrongPassword123!',
  };

  it('registers a user, normalizes email, returns JWT, and never exposes passwordHash', async () => {
    const res = await request(app).post('/api/auth/register').send(validUser);

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.data.token).toBeTruthy();
    expect(res.body.data.user.email).toBe('alice.johnson@example.com');
    expect(res.body.data.user.name).toBe('Alice Johnson');
    expect(res.body.data.user.passwordHash).toBeUndefined();
    expect(res.body.data.user.tokenVersion).toBeUndefined();
  });

  it('rejects duplicate email registration regardless of casing', async () => {
    await request(app).post('/api/auth/register').send(validUser);

    const res = await request(app).post('/api/auth/register').send({
      name: 'Alice Clone',
      email: 'alice.johnson@example.com',
      password: 'AnotherPassword123!',
    });

    expect(res.status).toBe(409);
    expect(res.body.success).toBe(false);
  });

  it('logs in with valid credentials and returns generic error on invalid credentials', async () => {
    await request(app).post('/api/auth/register').send(validUser);

    const okRes = await request(app).post('/api/auth/login').send({
      email: 'ALICE.JOHNSON@EXAMPLE.COM',
      password: validUser.password,
    });
    expect(okRes.status).toBe(200);
    expect(okRes.body.data.token).toBeTruthy();
    expect(okRes.body.data.user.passwordHash).toBeUndefined();

    const wrongPassRes = await request(app).post('/api/auth/login').send({
      email: 'alice.johnson@example.com',
      password: 'WrongPassword!',
    });
    const wrongEmailRes = await request(app).post('/api/auth/login').send({
      email: 'nonexistent@example.com',
      password: 'WrongPassword!',
    });

    expect(wrongPassRes.status).toBe(401);
    expect(wrongEmailRes.status).toBe(401);
    expect(wrongPassRes.body.message).toBe('Invalid email or password');
    expect(wrongEmailRes.body.message).toBe('Invalid email or password');
  });

  it('rejects missing, invalid, and expired JWT tokens', async () => {
    const noAuth = await request(app).get('/api/auth/me');
    expect(noAuth.status).toBe(401);

    const badAuth = await request(app)
      .get('/api/auth/me')
      .set('Authorization', 'Bearer not-a-valid-jwt');
    expect(badAuth.status).toBe(401);

    const expiredToken = jwt.sign(
      { sub: '507f1f77bcf86cd799439011', tokenVersion: 0 },
      process.env.JWT_SECRET,
      { expiresIn: -10 }
    );
    const expiredAuth = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${expiredToken}`);
    expect(expiredAuth.status).toBe(401);
    expect(expiredAuth.body.message).toMatch(/expired/i);
  });

  it('invalidates the active token on logout via tokenVersion', async () => {
    const reg = await request(app).post('/api/auth/register').send(validUser);
    const { token } = reg.body.data;

    const beforeLogout = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${token}`);
    expect(beforeLogout.status).toBe(200);

    const logoutRes = await request(app)
      .post('/api/auth/logout')
      .set('Authorization', `Bearer ${token}`);
    expect(logoutRes.status).toBe(200);

    const afterLogout = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${token}`);
    expect(afterLogout.status).toBe(401);
  });
});
