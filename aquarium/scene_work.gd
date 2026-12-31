extends Node
# Only supply detached objects. Attach and touch the live scene on the main thread.
var task=-1

static func start(host,job:Callable):
	var guard=new()
	host.add_child(guard)
	guard.task=WorkerThreadPool.add_task(job)
	return guard

static func run(host,job:Callable):
	await start(host,job).finish()

func finish():
	while task>=0 and not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	join()
	queue_free()

func join():
	if task>=0:
		WorkerThreadPool.wait_for_task_completion(task)
		task=-1

func _exit_tree():
	join()
