require "test_helper"

class MemoriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
  end

  test "renders the memory index" do
    get memories_path
    assert_response :success
    assert_select "h1", text: "Memoria"
  end

  test "creates a note" do
    assert_difference -> { @user.memories.count }, 1 do
      post memories_path, params: { memory: { kind: "note", title: "Recordar pan", body: "Comprar pan", tags_text: "casa, comida" } }
    end

    memory = @user.memories.order(:id).last
    assert_redirected_to memory_path(memory)
    assert_equal %w[casa comida], memory.tags_list
  end

  test "creates an event and schedules reminders" do
    assert_difference -> { @user.memories.count }, 1 do
      post memories_path, params: {
        memory: {
          kind: "event", title: "Concierto", event_at: "2027-06-12T21:00",
          reminder_offsets: [ "-1440", "-60" ]
        }
      }
    end

    memory = @user.memories.order(:id).last
    assert_equal "event", memory.kind
    assert_equal 2, memory.memory_reminders.pending.count
  end

  test "reveals a secret only for secret memories" do
    secret = @user.memories.create!(kind: "secret", title: "WiFi", secret: "abc123")
    note = @user.memories.create!(kind: "note", title: "Nota", body: "Hola")

    get reveal_memory_path(secret), as: :json
    assert_response :success
    assert_equal "abc123", JSON.parse(response.body)["secret"]

    get reveal_memory_path(note), as: :json
    assert_response :not_found
  end

  test "keeps the stored secret when the edit form leaves it blank" do
    memory = @user.memories.create!(kind: "secret", title: "WiFi", secret: "abc123")

    patch memory_path(memory), params: { memory: { title: "WiFi de casa", secret: "" } }

    assert_equal "abc123", memory.reload.secret
  end

  test "updates and deletes a memory" do
    memory = @user.memories.create!(kind: "note", title: "Antes", body: "Texto")

    patch memory_path(memory), params: { memory: { title: "Después" } }
    assert_redirected_to memory_path(memory)
    assert_equal "Después", memory.reload.title

    assert_difference -> { @user.memories.count }, -1 do
      delete memory_path(memory)
    end
    assert_redirected_to memories_path(tab: "notes")
  end
end
