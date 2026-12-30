class_name JobQueue
extends RefCounted
## Runs work on Godot's worker threads and hands results back on the main thread.
##
## Work must not touch the scene tree or change data that anything else uses.

class Task:
	var on_done: Callable
	## Written by the worker, read only after the task has completed.
	var result: Variant

var _limit: int
var _tasks: Dictionary[int, Task] = {}


func _init(limit: int) -> void:
	_limit = limit


func has_room() -> bool:
	return _tasks.size() < _limit


func is_idle() -> bool:
	return _tasks.is_empty()


## Calls `on_done` with the result of `work`, later, from collect().
func add(work: Callable, on_done: Callable, high_priority: bool = false) -> void:
	var task := Task.new()
	task.on_done = on_done
	_tasks[WorkerThreadPool.add_task(_run.bind(task, work), high_priority)] = task


## Delivers finished results until the time budget is used up.
func collect(budget_microseconds: int) -> void:
	var started := Time.get_ticks_usec()
	for task: int in _tasks.keys():
		if not WorkerThreadPool.is_task_completed(task):
			continue
		_finish(task)
		if Time.get_ticks_usec() - started > budget_microseconds:
			return


## Blocks until all work has ended, and discards the results.
func cancel_all() -> void:
	for task: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()


static func _run(task: Task, work: Callable) -> void:
	task.result = work.call()


func _finish(id: int) -> void:
	# Also releases the task inside the pool.
	WorkerThreadPool.wait_for_task_completion(id)
	var task := _tasks[id]
	_tasks.erase(id)
	task.on_done.call(task.result)
