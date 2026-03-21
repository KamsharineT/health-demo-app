import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import App from './App';

// Mock the entire api module so no real HTTP calls are made
jest.mock('./api', () => ({
  clearTokens: jest.fn(),
  getHealth: jest.fn().mockResolvedValue({ data: { status: 'ok' } }),
  getItems: jest.fn().mockResolvedValue({ data: [] }),
  login: jest.fn(),
}));

describe('App', () => {
  beforeEach(() => {
    localStorage.clear();
    jest.clearAllMocks();
  });

  test('shows login form when no token is stored', () => {
    render(<App />);
    expect(screen.getByText('Login')).toBeInTheDocument();
    expect(screen.getByPlaceholderText('Username')).toBeInTheDocument();
    expect(screen.getByPlaceholderText('Password')).toBeInTheDocument();
  });

  test('shows dashboard with logout button when access token exists', () => {
    localStorage.setItem('access_token', 'fake-token');
    render(<App />);
    expect(screen.getByText('Logout')).toBeInTheDocument();
    expect(screen.getByText(/Demo - Synapxe/i)).toBeInTheDocument();
  });

  test('clears tokens and returns to login on logout click', async () => {
    const { clearTokens } = require('./api');
    localStorage.setItem('access_token', 'fake-token');
    render(<App />);

    fireEvent.click(screen.getByText('Logout'));

    expect(clearTokens).toHaveBeenCalledTimes(1);
    await waitFor(() => {
      expect(screen.getByText('Login')).toBeInTheDocument();
    });
  });

  test('transitions to dashboard after successful login', async () => {
    const { login } = require('./api');
    login.mockResolvedValueOnce({});

    render(<App />);
    expect(screen.getByText('Login')).toBeInTheDocument();

    fireEvent.change(screen.getByPlaceholderText('Username'), {
      target: { value: 'testuser' },
    });
    fireEvent.change(screen.getByPlaceholderText('Password'), {
      target: { value: 'testpass' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Login' }));

    await waitFor(() => {
      expect(screen.getByText('Logout')).toBeInTheDocument();
    });
  });

  test('shows error message on failed login', async () => {
    const { login } = require('./api');
    login.mockRejectedValueOnce(new Error('Unauthorized'));

    render(<App />);
    fireEvent.change(screen.getByPlaceholderText('Username'), {
      target: { value: 'baduser' },
    });
    fireEvent.change(screen.getByPlaceholderText('Password'), {
      target: { value: 'badpass' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Login' }));

    await waitFor(() => {
      expect(screen.getByText(/Login failed/i)).toBeInTheDocument();
    });
  });
});
