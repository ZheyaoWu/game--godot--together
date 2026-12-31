extends Node
# Only supply detached objects. Attach and touch the live scene on the main thread.
var task=-1

static func run(host,job:Callable):
	var guard=new()
	host.add_child(guard)
	guard.task=WorkerThreadPool.add_task(job)
	while not WorkerThreadPool.is_task_completed(guard.task):
		await host.get_tree().process_frame
	guard.join()
	guard.queue_free()

func join():
	if task>=0:
		WorkerThreadPool.wait_for_task_completion(task)
		task=-1

func _exit_tree():
	join()
