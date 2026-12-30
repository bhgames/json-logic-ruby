require 'minitest/autorun'
require 'json_logic'

class ArrayArgumentTest < Minitest::Test
  def evaluate(op, data)
    JSONLogic.apply({ op => [{ 'var' => 'data' }] }, { 'data' => data })
  end

  def test_single_argument_from_variable
    assert_equal 1, evaluate('+', [1, 2])
    assert_equal 1, JSONLogic.apply({ '+' => [[1, 2]] }, {})
    assert_equal 3, JSONLogic.apply({ '+' => [1, 2] }, {})
    assert_equal 6, JSONLogic.apply({ '+' => [[1, 2], 5] }, {})
    assert_equal 1, JSONLogic.apply({ :+ => [{ var: 'data' }] }, { data: [1, 2] })
  end

  def test_numeric_prefix_in_array
    assert_equal(-450, evaluate('+', [' -4.50E+2kg', '2']))
    assert_equal 300, evaluate('+', ['3.e2'])
    assert_equal 1, evaluate('+', ['1_234'])
    assert_equal 4, evaluate('+', [[4, 9], '2'])
    assert_equal 12, evaluate('+', ["\uFEFF12.0"])
    assert_equal(-Float::INFINITY, evaluate('+', ['-Infinity']))
  end

  def test_no_numeric_prefix
    [[], [false], [nil], ['not numeric'], [[], 99]].each do |value|
      assert evaluate('+', value).nan?, value.inspect
    end
  end

  def test_nested_and_cyclic_data
    cyclic = []
    cyclic << cyclic
    assert evaluate('+', cyclic).nan?
    assert evaluate('+', ["\u008545"]).nan?
    assert_equal 45, evaluate('+', ["\u00A045"])
  end

  def test_array_truthiness
    [[], [0], [false], [''], [nil], [[]]].each do |value|
      assert_equal value.empty?, evaluate('!', value)
      assert_equal !value.empty?, evaluate('!!', value)
    end
  end

  def test_control_expressions_preserve_one_array
    %w[and or if ?:].each do |op|
      [[], [0], [false, 3], [[1], [2]]].each do |value|
        assert_equal value, evaluate(op, value), op
      end
    end
  end

  def test_merge_is_shallow
    list = [[1, 2].freeze, [3].freeze].freeze
    assert_equal [[1, 2], [3]], evaluate('merge', list)
    assert_equal [[1, 2], [3], 4], JSONLogic.apply({ 'merge' => [list, [4]] }, {})
  end

  def test_missing_and_custom_operators_keep_their_existing_contract
    assert_equal ['b'], JSONLogic.apply({ 'missing' => [['a', 'b']] }, { 'a' => true })
    name = 'argument_test_identity'
    JSONLogic.add_operation(name, ->(v, d) { [v, d['data']] })
    assert_equal [[1, 2], [1, 2]], evaluate(name, [1, 2])
  ensure
    JSONLogic::Operation::CUSTOM_LAMBDAS.delete(name)
  end
end
