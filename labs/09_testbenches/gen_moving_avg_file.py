# The model in Python. sim.sh runs it before the simulation and saves the output as vectors.txt.
# Each line has a sample and the expected average, in hexadecimal.
import random
random.seed(1)
history = [0, 0, 0, 0]
for i in range(1000):
    x = random.choice([0, 255, random.randint(0, 255)])
    history = [x] + history[:3]
    print('%02x %02x' % (x, sum(history) // 4))
