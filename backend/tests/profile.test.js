const request = require('supertest');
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

describe('Profile & Password Management API', () => {
  it('retrieves and updates profile and prevents duplicate emails', async () => {
    const user1Res = await request(app).post('/api/auth/register').send({
      name: 'User One',
      email: 'one@example.com',
      password: 'Password123!',
    });
    const token1 = user1Res.body.data.token;

    await request(app).post('/api/auth/register').send({
      name: 'User Two',
      email: 'two@example.com',
      password: 'Password123!',
    });

    const getRes = await request(app)
      .get('/api/profile')
      .set('Authorization', `Bearer ${token1}`);
    expect(getRes.status).toBe(200);
    expect(getRes.body.data.user.email).toBe('one@example.com');
    expect(getRes.body.data.user.passwordHash).toBeUndefined();

    const conflictRes = await request(app)
      .put('/api/profile')
      .set('Authorization', `Bearer ${token1}`)
      .send({ email: 'TWO@example.com' });
    expect(conflictRes.status).toBe(409);

    const updateRes = await request(app)
      .put('/api/profile')
      .set('Authorization', `Bearer ${token1}`)
      .send({ name: 'User One Updated', email: 'ONE.UPDATED@example.com' });
    expect(updateRes.status).toBe(200);
    expect(updateRes.body.data.user.name).toBe('User One Updated');
    expect(updateRes.body.data.user.email).toBe('one.updated@example.com');
  });

  it('changes password and invalidates existing JWT tokens via tokenVersion', async () => {
    const reg = await request(app).post('/api/auth/register').send({
      name: 'Security User',
      email: 'sec@example.com',
      password: 'OldPassword123!',
    });
    const oldToken = reg.body.data.token;

    // Wrong current password rejected
    const wrongCurrent = await request(app)
      .patch('/api/profile/password')
      .set('Authorization', `Bearer ${oldToken}`)
      .send({
        currentPassword: 'WrongPassword123!',
        newPassword: 'NewPassword456!',
      });
    expect(wrongCurrent.status).toBe(400);

    // Valid password change
    const changeRes = await request(app)
      .patch('/api/profile/password')
      .set('Authorization', `Bearer ${oldToken}`)
      .send({
        currentPassword: 'OldPassword123!',
        newPassword: 'NewPassword456!',
      });
    expect(changeRes.status).toBe(200);

    // Old token must now be rejected
    const useOldToken = await request(app)
      .get('/api/tasks')
      .set('Authorization', `Bearer ${oldToken}`);
    expect(useOldToken.status).toBe(401);

    // Old password cannot log in
    const oldPassLogin = await request(app).post('/api/auth/login').send({
      email: 'sec@example.com',
      password: 'OldPassword123!',
    });
    expect(oldPassLogin.status).toBe(401);

    // New password logs in successfully
    const newPassLogin = await request(app).post('/api/auth/login').send({
      email: 'sec@example.com',
      password: 'NewPassword456!',
    });
    expect(newPassLogin.status).toBe(200);
    expect(newPassLogin.body.data.token).toBeTruthy();
  });
});
