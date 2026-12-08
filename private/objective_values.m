function obj = objective_values(population)
obj = round(reshape([population.obj], 2, []).',9);
end
