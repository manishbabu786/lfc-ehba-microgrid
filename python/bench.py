import numpy as np
def u(x, a, k, m): return k * ((x - a) ** m) * (x > a) + k * ((-x - a) ** m) * (x < -a)
def F1(X): return np.sum(X**2, 1)
def F2(X): return np.sum(np.abs(X), 1) + np.prod(np.abs(X), 1)
def F3(X): return np.sum(np.cumsum(X, 1) ** 2, 1)
def F4(X): return np.max(np.abs(X), 1)
def F5(X): return np.sum(100 * (X[:, 1:] - X[:, :-1] ** 2) ** 2 + (X[:, :-1] - 1) ** 2, 1)
def F6(X): return np.sum(np.floor(X + 0.5) ** 2, 1)
_rq = np.random.default_rng(99)
def F7(X): return np.sum(np.arange(1, X.shape[1] + 1) * X ** 4, 1) + _rq.random(len(X))
def F8(X): return np.sum(-X * np.sin(np.sqrt(np.abs(X))), 1)
def F9(X): return np.sum(X**2 - 10 * np.cos(2 * np.pi * X) + 10, 1)
def F10(X):
    d = X.shape[1]
    return -20*np.exp(-0.2*np.sqrt(np.sum(X**2,1)/d)) - np.exp(np.sum(np.cos(2*np.pi*X),1)/d) + 20 + np.e
def F11(X): return np.sum(X**2,1)/4000 - np.prod(np.cos(X/np.sqrt(np.arange(1,X.shape[1]+1))),1) + 1
def F12(X):
    d = X.shape[1]; y = 1 + (X + 1) / 4
    return np.pi/d*(10*np.sin(np.pi*y[:,0])**2 + np.sum((y[:,:-1]-1)**2*(1+10*np.sin(np.pi*y[:,1:])**2),1)
                    + (y[:,-1]-1)**2) + np.sum(u(X,10,100,4),1)
def F13(X):
    return 0.1*(np.sin(3*np.pi*X[:,0])**2 + np.sum((X[:,:-1]-1)**2*(1+np.sin(3*np.pi*X[:,1:])**2),1)
                + (X[:,-1]-1)**2*(1+np.sin(2*np.pi*X[:,-1])**2)) + np.sum(u(X,5,100,4),1)
FUNCS = {'F1':(F1,100),'F2':(F2,10),'F3':(F3,100),'F4':(F4,100),'F5':(F5,30),'F6':(F6,100),
         'F7':(F7,1.28),'F8':(F8,500),'F9':(F9,5.12),'F10':(F10,32),'F11':(F11,600),
         'F12':(F12,50),'F13':(F13,50)}
