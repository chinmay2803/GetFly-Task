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

async function createAuthUser() {
  const res = await request(app).post('/api/auth/register').send({
    name: 'Task Tester',
    email: 'tester@example.com',
    password: 'Password123!',
  });
  return res.body.data.token;
}

describe('Task Edge Cases, Validation, Filtering, and Dashboard Summary', () => {
  it('validates bad input: empty title, invalid priority, invalid ID, nonexistent task, negative pagination', async () => {
    const token = await createAuthUser();
    const futureDate = new Date(Date.now() + 86400000).toISOString();

    const emptyTitle = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${token}`)
      .send({ title: '   ', priority: 'Medium', dueDate: futureDate });
    expect(emptyTitle.status).toBe(400);

    const longTitle = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${token}`)
      .send({ title: 'a'.repeat(121), priority: 'Medium', dueDate: futureDate });
    expect(longTitle.status).toBe(400);

    const invalidPriority = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${token}`)
      .send({ title: 'Valid Title', priority: 'Urgent', dueDate: futureDate });
    expect(invalidPriority.status).toBe(400);

    const badDate = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${token}`)
      .send({ title: 'Valid Title', priority: 'Low', dueDate: 'not-a-date' });
    expect(badDate.status).toBe(400);

    const invalidId = await request(app)
      .get('/api/tasks/not-a-valid-id')
      .set('Authorization', `Bearer ${token}`);
    expect(invalidId.status).toBe(400);

    const missingTask = await request(app)
      .get('/api/tasks/507f1f77bcf86cd799439011')
      .set('Authorization', `Bearer ${token}`);
    expect(missingTask.status).toBe(404);

    const negativePage = await request(app)
      .get('/api/tasks?page=-1&limit=10')
      .set('Authorization', `Bearer ${token}`);
    expect(negativePage.status).toBe(400);

    const zeroLimit = await request(app)
      .get('/api/tasks?page=1&limit=0')
      .set('Authorization', `Bearer ${token}`);
    expect(zeroLimit.status).toBe(400);
  });

  it('handles empty task list and search returning zero results', async () => {
    const token = await createAuthUser();

    const emptyList = await request(app)
      .get('/api/tasks')
      .set('Authorization', `Bearer ${token}`);
    expect(emptyList.status).toBe(200);
    expect(emptyList.body.data.tasks).toEqual([]);
    expect(emptyList.body.data.pagination.total).toBe(0);

    await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${token}`)
      .send({
        title: 'Prepare Internship Report',
        description: 'Document Express and Flutter architecture',
        priority: 'High',
        dueDate: new Date(Date.now() + 86400000).toISOString(),
      });

    const zeroSearch = await request(app)
      .get('/api/tasks?search=nonexistentkeyword123')
      .set('Authorization', `Bearer ${token}`);
    expect(zeroSearch.status).toBe(200);
    expect(zeroSearch.body.data.tasks).toEqual([]);
    expect(zeroSearch.body.data.pagination.total).toBe(0);

    const descMatch = await request(app)
      .get('/api/tasks?search=flutter')
      .set('Authorization', `Bearer ${token}`);
    expect(descMatch.status).toBe(200);
    expect(descMatch.body.data.tasks).toHaveLength(1);
  });

  it('handles past due dates, completing overdue tasks, reopening overdue tasks, and 7-day upcoming window', async () => {
    const token = await createAuthUser();

    const pastDate = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();
    const upcomingDate = new Date(Date.now() + 3 * 24 * 60 * 60 * 1000).toISOString();
    const farFutureDate = new Date(Date.now() + 14 * 24 * 60 * 60 * 1000).toISOString();

    const overdueRes = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${token}`)
      .send({
        title: 'Overdue Task',
        priority: 'High',
        dueDate: pastDate,
      });
    const overdueId = overdueRes.body.data.task.id;

    await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${token}`)
      .send({
        title: 'Upcoming 3-Day Task',
        priority: 'Medium',
        dueDate: upcomingDate,
      });

    await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${token}`)
      .send({
        title: 'Far Future 14-Day Task',
        priority: 'Low',
        dueDate: farFutureDate,
      });

    // Check summary before completing overdue task
    const summary1 = await request(app)
      .get('/api/tasks/summary')
      .set('Authorization', `Bearer ${token}`);
    expect(summary1.status).toBe(200);
    expect(summary1.body.data.counts).toEqual({
      total: 3,
      pending: 3,
      completed: 0,
      overdue: 1,
      upcoming: 1,
    });

    // Complete overdue task -> must not appear as overdue anymore
    await request(app)
      .patch(`/api/tasks/${overdueId}/complete`)
      .set('Authorization', `Bearer ${token}`);

    const summary2 = await request(app)
      .get('/api/tasks/summary')
      .set('Authorization', `Bearer ${token}`);
    expect(summary2.body.data.counts).toEqual({
      total: 3,
      pending: 2,
      completed: 1,
      overdue: 0,
      upcoming: 1,
    });

    const overdueFilter = await request(app)
      .get('/api/tasks?status=overdue')
      .set('Authorization', `Bearer ${token}`);
    expect(overdueFilter.body.data.tasks).toHaveLength(0);

    // Reopen overdue task -> must become overdue again
    await request(app)
      .patch(`/api/tasks/${overdueId}/reopen`)
      .set('Authorization', `Bearer ${token}`);

    const summary3 = await request(app)
      .get('/api/tasks/summary')
      .set('Authorization', `Bearer ${token}`);
    expect(summary3.body.data.counts).toEqual({
      total: 3,
      pending: 3,
      completed: 0,
      overdue: 1,
      upcoming: 1,
    });

    // Sort by priority desc (High -> Medium -> Low)
    const sortedByPriority = await request(app)
      .get('/api/tasks?sortBy=priority&sortOrder=desc')
      .set('Authorization', `Bearer ${token}`);
    expect(sortedByPriority.status).toBe(200);
    expect(sortedByPriority.body.data.tasks.map((t) => t.priority)).toEqual([
      'High',
      'Medium',
      'Low',
    ]);
  });
});
