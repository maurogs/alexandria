require "test_helper"

class MemoryTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "encrypts the secret at rest" do
    memory = @user.memories.create!(kind: "secret", title: "WiFi", secret: "clave-secreta-123")
    raw = Memory.connection.select_value("SELECT secret FROM memories WHERE id = #{memory.id}")

    assert_equal "clave-secreta-123", memory.reload.secret
    assert_not_includes raw.to_s, "clave-secreta-123"
  end

  test "yearly events point to the next anniversary" do
    memory = @user.memories.create!(
      kind: "event",
      title: "Cumpleaños",
      event_at: Time.zone.local(1990, 5, 12, 9, 0),
      recurrence: "yearly"
    )

    assert memory.next_occurrence_at >= Time.current
    assert_equal 5, memory.next_occurrence_at.in_time_zone.month
    assert_equal 12, memory.next_occurrence_at.in_time_zone.day
  end

  test "an all-day event today is still upcoming" do
    memory = @user.memories.create!(
      kind: "event", title: "Cumpleaños", all_day: true,
      event_at: Date.current.in_time_zone.beginning_of_day
    )

    assert_includes Memory.upcoming, memory
  end

  test "schedules the default reminders for a future event" do
    memory = @user.memories.create!(
      kind: "event",
      title: "Concierto",
      event_at: 10.days.from_now.change(hour: 21, min: 0)
    )

    assert_equal 2, memory.memory_reminders.pending.count
    assert memory.memory_reminders.pending.all? { |reminder| reminder.remind_at > Time.current }
  end

  test "search skips secrets" do
    secret = @user.memories.create!(kind: "secret", title: "WiFi de casa", secret: "x")
    note = @user.memories.create!(kind: "note", title: "WiFi del bar", body: "La contraseña está en la barra")

    results = Memory.search("WiFi")
    assert_includes results, note
    assert_not_includes results, secret
    assert_includes Memory.search_secrets("WiFi"), secret
  end

  test "adds a comma-separated tags list" do
    memory = @user.memories.create!(kind: "note", title: "Prueba", tags_text: "uno, Dos, uno")
    assert_equal %w[uno dos], memory.tags_list
  end
end

class MemoryScheduleTest < ActiveSupport::TestCase
  test "the day-before reminder lands at 09:00" do
    memory = users(:one).memories.create!(
      kind: "event",
      title: "Concierto",
      event_at: Time.zone.local(2027, 6, 12, 21, 0)
    )
    reminder = memory.memory_reminders.pending.order(:remind_at).first

    assert_equal 9, reminder.remind_at.in_time_zone.hour
    assert_equal Date.new(2027, 6, 11), reminder.remind_at.in_time_zone.to_date
  end
end
