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

async function registerAndAuth(name, email, password = 'Password123!') {
  const res = await request(app).post('/api/auth/register').send({
    name,
    email,
    password,
  });
  expect(res.status).toBe(201);
  return {
    token: res.body.data.token,
    user: res.body.data.user,
  };
}

describe('Task Ownership & Privacy Security Tests', () => {
  it('enforces strict task ownership across User A and User B for all operations', async () => {
    // 1-3. Register and authenticate User A and User B
    const userA = await registerAndAuth('User A', 'usera@example.com');
    const userB = await registerAndAuth('User B', 'userb@example.com');

    const dueDate = new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString();

    // 4. User A creates a task
    const createRes = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${userA.token}`)
      .send({
        title: 'User A Private Task',
        description: 'Confidential assignment notes',
        priority: 'High',
        dueDate,
      });

    expect(createRes.status).toBe(201);
    const taskId = createRes.body.data.task.id;
    expect(createRes.body.data.task.userId).toBe(userA.user.id);

    // 5. User A can retrieve, update, complete, and reopen their task
    const getARes = await request(app)
      .get(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${userA.token}`);
    expect(getARes.status).toBe(200);
    expect(getARes.body.data.task.id).toBe(taskId);

    const updateARes = await request(app)
      .put(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${userA.token}`)
      .send({ title: 'User A Updated Task', priority: 'Medium' });
    expect(updateARes.status).toBe(200);
    expect(updateARes.body.data.task.title).toBe('User A Updated Task');

    const completeARes = await request(app)
      .patch(`/api/tasks/${taskId}/complete`)
      .set('Authorization', `Bearer ${userA.token}`);
    expect(completeARes.status).toBe(200);
    expect(completeARes.body.data.task.isCompleted).toBe(true);
    expect(completeARes.body.data.task.completedAt).toBeTruthy();

    const reopenARes = await request(app)
      .patch(`/api/tasks/${taskId}/reopen`)
      .set('Authorization', `Bearer ${userA.token}`);
    expect(reopenARes.status).toBe(200);
    expect(reopenARes.body.data.task.isCompleted).toBe(false);
    expect(reopenARes.body.data.task.completedAt).toBeNull();

    // 6. User B cannot retrieve User A's task
    const getBRes = await request(app)
      .get(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${userB.token}`);
    expect([403, 404]).toContain(getBRes.status);

    // 7. User B cannot update User A's task
    const updateBRes = await request(app)
      .put(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${userB.token}`)
      .send({ title: 'Hacked by B' });
    expect([403, 404]).toContain(updateBRes.status);

    // 8. User B cannot complete or reopen User A's task
    const completeBRes = await request(app)
      .patch(`/api/tasks/${taskId}/complete`)
      .set('Authorization', `Bearer ${userB.token}`);
    expect([403, 404]).toContain(completeBRes.status);

    const reopenBRes = await request(app)
      .patch(`/api/tasks/${taskId}/reopen`)
      .set('Authorization', `Bearer ${userB.token}`);
    expect([403, 404]).toContain(reopenBRes.status);

    // 9. User B cannot delete User A's task
    const deleteBRes = await request(app)
      .delete(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${userB.token}`);
    expect([403, 404]).toContain(deleteBRes.status);

    // 10. User B's task list and summary never contain User A's task
    const listBRes = await request(app)
      .get('/api/tasks')
      .set('Authorization', `Bearer ${userB.token}`);
    expect(listBRes.status).toBe(200);
    expect(listBRes.body.data.tasks).toEqual([]);
    expect(listBRes.body.data.pagination.total).toBe(0);

    const summaryBRes = await request(app)
      .get('/api/tasks/summary')
      .set('Authorization', `Bearer ${userB.token}`);
    expect(summaryBRes.status).toBe(200);
    expect(summaryBRes.body.data.counts.total).toBe(0);

    // Verify User A's task is still intact and User A can delete it
    const verifyARes = await request(app)
      .get(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${userA.token}`);
    expect(verifyARes.status).toBe(200);
    expect(verifyARes.body.data.task.title).toBe('User A Updated Task');

    const deleteARes = await request(app)
      .delete(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${userA.token}`);
    expect(deleteARes.status).toBe(200);

    const afterDeleteRes = await request(app)
      .get(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${userA.token}`);
    expect(afterDeleteRes.status).toBe(404);
  });

  it('ignores client-supplied userId and derives ownership strictly from JWT', async () => {
    const userA = await registerAndAuth('User A', 'a2@example.com');
    const userB = await registerAndAuth('User B', 'b2@example.com');

    const createAsB = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${userB.token}`)
      .send({
        userId: userA.user.id,
        title: 'Spoof attempt task',
        priority: 'Low',
        dueDate: new Date(Date.now() + 86400000).toISOString(),
      });

    expect(createAsB.status).toBe(201);
    expect(createAsB.body.data.task.userId).toBe(userB.user.id);

    const listARes = await request(app)
      .get('/api/tasks')
      .set('Authorization', `Bearer ${userA.token}`);
    expect(listARes.body.data.tasks).toHaveLength(0);
  });

  it('rejects unauthenticated requests to all task and profile endpoints', async () => {
    const fakeId = '507f1f77bcf86cd799439011';
    const checks = [
      request(app).get('/api/tasks'),
      request(app).get('/api/tasks/summary'),
      request(app).post('/api/tasks').send({ title: 'No auth' }),
      request(app).get(`/api/tasks/${fakeId}`),
      request(app).put(`/api/tasks/${fakeId}`).send({ title: 'No auth' }),
      request(app).patch(`/api/tasks/${fakeId}/complete`),
      request(app).patch(`/api/tasks/${fakeId}/reopen`),
      request(app).delete(`/api/tasks/${fakeId}`),
      request(app).get('/api/profile'),
      request(app).put('/api/profile').send({ name: 'No auth' }),
      request(app)
        .patch('/api/profile/password')
        .send({ currentPassword: 'a', newPassword: 'Password123!' }),
    ];

    const responses = await Promise.all(checks);
    for (const res of responses) {
      expect(res.status).toBe(401);
    }
  });
});
